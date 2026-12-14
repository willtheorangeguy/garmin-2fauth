import Toybox.Communications;
import Toybox.Lang;
import Toybox.System;
import Toybox.Time;

class TwoFAuthClient {
    private var _base = "";
    private var _sessionToken = null;
    private var _serial = 0;
    private var _pending = false;
    private var _started = 0;
    private var _notBefore = 0;
    private var _callback;

    function initialize(callback) { _callback = callback; }

    function configure(base, sessionToken) {
        cancel();
        _base = base;
        _sessionToken = sessionToken;
    }

    function clear() {
        cancel();
        _sessionToken = null;
        _base = "";
    }

    function cancel() {
        _serial += 1;
        if (_pending) {
            _pending = false;
            Communications.cancelAllRequests();
        }
    }

    function accounts() { return request("/twofaccounts?withSecret=0"); }
    function groups() { return request("/groups"); }

    function otp(account) {
        if (!account.supported()) { return false; }
        return request("/twofaccounts/" + account.id + "?withSecret=0&withOtp=1");
    }

    function retrySeconds() {
        var remaining = _notBefore - System.getTimer();
        return remaining > 0 && remaining <= 60000 ? (remaining + 999) / 1000 : 0;
    }

    private function request(path) {
        if (_pending || retrySeconds() > 0) { return false; }
        var token = _sessionToken == null ? Config.trim(Config.stringSetting("token")) : _sessionToken;
        if (_base.length() == 0 || !Config.validToken(token) || !Config.transportPermits(token)) { return false; }
        _serial += 1;
        _pending = true;
        _started = System.getTimer();
        try {
            Communications.makeWebRequest(_base + "/api/v1" + path, null, {
                :method => Communications.HTTP_REQUEST_METHOD_GET,
                :responseType => Communications.HTTP_RESPONSE_CONTENT_TYPE_JSON,
                :headers => {
                    "Accept" => "application/json",
                    "Authorization" => "Bearer " + token,
                    "Cache-Control" => "no-cache, no-store"
                },
                :context => _serial
            }, method(:receive));
        } catch (e) {
            _pending = false;
            return false;
        }
        return true;
    }

    function receive(status, data, serial) {
        if (!_pending || serial != _serial) { return; }
        _pending = false;
        if (status == 429) { _notBefore = System.getTimer() + 60000; }
        _callback.invoke(status, data, _started);
    }

    function describe(status) {
        if (status == 401 || status == 403) { return "Check or replace your access token."; }
        if (status == 404) { return "Check the server URL or refresh accounts."; }
        if (status == 429) { return "Too many requests. Wait one minute."; }
        if (status >= 500) { return "2FAuth is unavailable. Try again later."; }
        if (status >= 300 && status < 400) { return "Use the final HTTPS server URL."; }
        if (status == Communications.SECURE_CONNECTION_REQUIRED) { return "Check HTTPS and the server certificate."; }
        if (status == Communications.NETWORK_RESPONSE_TOO_LARGE ||
            status == Communications.NETWORK_RESPONSE_OUT_OF_MEMORY) { return "This account list exceeds the watch limit."; }
        if (status == Communications.INVALID_HTTP_BODY_IN_NETWORK_RESPONSE ||
            status == Communications.UNSUPPORTED_CONTENT_TYPE_IN_RESPONSE) { return "2FAuth sent an unsupported response."; }
        return "Check Garmin Connect and your server.";
    }
}

class Account {
    var id;
    var service;
    var username;
    var group;
    var kind;
    var digits;

    function initialize(data) {
        id = data["id"];
        username = ResponseParser.label(data["account"]);
        service = ResponseParser.label(data["service"]);
        if (service.length() == 0) { service = username.length() > 0 ? username : "Unnamed account"; }
        group = ResponseParser.id(data["group_id"]) ? data["group_id"] : 0;
        var type = data["otp_type"];
        kind = "totp".equals(type) ? "totp" : "unsupported";
        var count = data["digits"];
        digits = count instanceof Number && (count == 6 || count == 8) ? count : 0;
    }

    function supported() {
        return "totp".equals(kind) && digits instanceof Number && (digits == 6 || digits == 8);
    }
}

module ResponseParser {
    const LIMIT = 250;

    function id(value) { return value instanceof Number && value > 0; }

    function label(value) {
        if (!(value instanceof String)) { return ""; }
        // Substring uses character offsets on the SDK.
        return value.length() > 72 ? value.substring(0, 72) : value;
    }

    function accounts(data) {
        if (!(data instanceof Array)) { return null; }
        var result = [];
        for (var i = 0; i < data.size() && result.size() < LIMIT; i += 1) {
            var item = data[i];
            if (item instanceof Dictionary && id(item["id"])) {
                result.add(new Account(item));
            }
        }
        return result.size() == 0 && data.size() > 0 ? null : result;
    }

    function groups(data) {
        if (!(data instanceof Array)) { return null; }
        var result = [];
        for (var i = 0; i < data.size() && result.size() < LIMIT; i += 1) {
            var item = data[i];
            if (item instanceof Dictionary && id(item["id"]) && item["name"] instanceof String) {
                result.add([item["id"], label(item["name"])]);
            }
        }
        return result;
    }

    function otp(data, account, started, nowTick, nowEpoch) {
        if (!(data instanceof Dictionary) || !id(data["id"]) || data["id"] != account.id) { return :invalid; }
        if (!"totp".equals(data["otp_type"])) { return :type; }
        var block = data["otp"];
        var period = data["period"];
        if (!(block instanceof Dictionary) || !(period instanceof Number) || period < 1 || period > 86400) {
            return :invalid;
        }
        var password = block["password"];
        var generated = block["generated_at"];
        if (!(password instanceof String) || password.length() != account.digits || !Config.digits(password) ||
            !(generated instanceof Number) || generated < 1 || nowTick < started) { return :invalid; }
        return OtpWindow.create(password, period, generated, started, nowTick, nowEpoch);
    }
}

class OtpWindow {
    var text;
    var period;
    var expiresTick;
    var expiresEpoch;

    function initialize(password, step, tickLimit, epochLimit) {
        var center = password.length() / 2;
        text = password.substring(0, center) + " " + password.substring(center, password.length());
        period = step;
        expiresTick = tickLimit;
        expiresEpoch = epochLimit;
    }

    function remainingMillis(tick, epoch) {
        var remaining = expiresTick - tick;
        return remaining <= 0 || remaining > period * 1000 || epoch >= expiresEpoch ? 0 : remaining;
    }

    static function create(password, period, generated, started, nowTick, nowEpoch) {
        // generation time is server epoch seconds. Bound elapsed time from the
        // request start and allow one second for the server timestamp's quantization.
        var epochBoundary = generated - generated % period + period;
        var clockDelta = nowEpoch.toLong() - generated;
        var elapsed = nowTick.toLong() - started;
        if (clockDelta < -5 || clockDelta > (elapsed + 999) / 1000 + 5) { return :clock; }
        var tickBoundary = started.toLong() + (epochBoundary - generated - 1) * 1000;
        if (nowEpoch >= epochBoundary || tickBoundary <= nowTick || tickBoundary > 2147483647l) { return :expired; }
        return new OtpWindow(password, period, tickBoundary.toNumber(), epochBoundary);
    }
}
