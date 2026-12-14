import Toybox.Attention;
import Toybox.System;
import Toybox.Time;

class OtpSession {
    var account = null;
    var code = null;
    var status = "";
    var busy = false;
    private var _attempted = 0;
    private var _retryBoundary = false;
    private var _hasShownCode = false;
    private var _client;

    function initialize(client) { _client = client; }

    function start(selected) {
        clear();
        account = selected;
        if (!selected.supported()) {
            status = "This account uses an unsupported OTP type.";
            return;
        }
        request();
    }

    function clear() {
        account = null;
        code = null;
        busy = false;
        status = "";
        _retryBoundary = false;
        _hasShownCode = false;
        _boundaryUsed = false;
    }

    function request() {
        if (busy || account == null || !account.supported()) { return; }
        var tick = System.getTimer();
        var elapsed = tick - _attempted;
        if (_attempted != 0 && elapsed >= 0 && elapsed < 2000) {
            _retryBoundary = true;
            status = "Waiting for the next code";
            return;
        }
        _retryBoundary = false;
        _attempted = tick;
        busy = _client.otp(account);
        if (busy) { status = _hasShownCode ? "Refreshing code" : "Retrieving code"; }
        else { status = _client.retrySeconds() > 0 ? "Too many requests. Wait one minute." : "Check Garmin Connect and try again."; }
    }

    function receive(response, data, started) {
        busy = false;
        if (account == null) { return; }
        if (response != 200) { status = _client.describe(response); return; }
        var value = ResponseParser.otp(data, account, started, System.getTimer(), Time.now().value());
        if (value instanceof OtpWindow) {
            code = value;
            status = "";
            if (_hasShownCode && Config.flag("vibrate")) { Attention.vibrate([new Attention.VibeProfile(30, 90)]); }
            _hasShownCode = true;
        } else if (value == :expired) {
            status = "Code expired";
            // Only one automatic retry for a boundary race.
            if (Config.flag("autoRefresh") && !_retryBoundary) { armBoundary(); }
        } else if (value == :clock) {
            status = "Check the time on your watch and server.";
        } else {
            status = value == :type ? "This account uses an unsupported OTP type." : "2FAuth sent an unsupported response.";
        }
    }

    private var _boundaryUsed = false;

    function armBoundary() {
        if (_boundaryUsed) { return; }
        _boundaryUsed = true;
        _retryBoundary = true;
    }

    function tick() {
        if (code != null && remaining() == 0) {
            code = null;
            status = "Code expired";
            _boundaryUsed = false;
            if (Config.flag("autoRefresh")) { request(); }
        }
        var elapsed = System.getTimer() - _attempted;
        if (_retryBoundary && (elapsed < 0 || elapsed >= 2000)) {
            request();
        }
    }

    function manual() {
        if (code != null && remaining() > 0) { return; }
        _boundaryUsed = false;
        request();
    }

    function remaining() {
        return code == null ? 0 : code.remainingMillis(System.getTimer(), Time.now().value());
    }
}
