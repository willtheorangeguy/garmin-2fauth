import Toybox.Application.Storage;
import Toybox.Background;
import Toybox.Communications;
import Toybox.Cryptography;
import Toybox.Lang;
import Toybox.StringUtil;
import Toybox.System;
import Toybox.Time;

(:background)
module Vault {
    const KEY = "offlineVault1";
    const OWNER = "offlineVaultOwner1";
    const INTERVAL = 86400;
    const ALPHABET = "ABCDEFGHIJKLMNOPQRSTUVWXYZ234567";
    const LIMIT = 100;

    function settings() {
        var base = Config.normalize(Config.stringSetting("baseUrl"));
        var token = Config.trim(Config.stringSetting("token"));
        if (base == null || !Config.validToken(token)) { return null; }
        var hash = new Cryptography.Hash({:algorithm => Cryptography.HASH_SHA256});
        var bytes = StringUtil.convertEncodedString(token, {
            :fromRepresentation => StringUtil.REPRESENTATION_STRING_PLAIN_TEXT,
            :toRepresentation => StringUtil.REPRESENTATION_BYTE_ARRAY
        });
        hash.update(bytes);
        var identity = StringUtil.convertEncodedString(hash.digest(), {
            :fromRepresentation => StringUtil.REPRESENTATION_BYTE_ARRAY,
            :toRepresentation => StringUtil.REPRESENTATION_STRING_HEX
        });
        return [base, token, identity];
    }

    function read(config) {
        if (!active(config)) { return null; }
        var saved = Storage.getValue(KEY);
        if (!(saved instanceof Dictionary) || !config[0].equals(saved["url"]) ||
                !config[2].equals(saved["identity"]) || !(saved["accounts"] instanceof Array) ||
                !(saved["groups"] instanceof Array) || !(saved["synced"] instanceof Number)) { return null; }
        return saved;
    }

    function active(config) {
        return config != null && (config[0] + "|" + config[2]).equals(Storage.getValue(OWNER));
    }

    function configure(config) {
        if (active(config)) { return; }
        Storage.deleteValue(OWNER);
        Storage.deleteValue(KEY);
        if (config != null) { Storage.setValue(OWNER, config[0] + "|" + config[2]); }
    }

    function due(saved, now) {
        return saved == null || now < saved["synced"] || now - saved["synced"] >= INTERVAL;
    }

    function schedule(afterAttempt) {
        var config = settings();
        if (!active(config)) { return; }
        var saved = read(config);
        var now = Time.now();
        var delay = INTERVAL;
        if (!afterAttempt) {
            delay = saved == null ? 300 : INTERVAL - (now.value() - saved["synced"]);
            if (delay < 300) { delay = 300; }
            if (delay > INTERVAL) { delay = INTERVAL; }
        }
        Background.registerForTemporalEvent(now.add(new Time.Duration(delay)));
    }

    function name(value, limit) {
        if (!(value instanceof String)) { return ""; }
        return value.length() > limit ? value.substring(0, limit) : value;
    }

    function integer(value) { return value instanceof Number && value > 0; }

    function seed(value) {
        if (!(value instanceof String) || value.length() < 2 || value.length() > 160) { return null; }
        var key = value.toUpper();
        var padding = key.find("=");
        if (padding != null) {
            if (!Config.allowed(key.substring(padding, key.length()), "=")) { return null; }
            key = key.substring(0, padding);
        }
        var length = key.length();
        var residue = length % 8;
        if (length < 2 || residue == 1 || residue == 3 || residue == 6 ||
                !Config.allowed(key, ALPHABET)) { return null; }
        var spareBits = (length * 5) % 8;
        var lastDigit = ALPHABET.find(key.substring(length - 1, length));
        if ((lastDigit & ((1 << spareBits) - 1)) != 0) { return null; }
        return key;
    }

    function accounts(raw) {
        if (!(raw instanceof Array) || raw.size() > LIMIT) { return null; }
        var result = [];
        var seen = {};
        for (var i = 0; i < raw.size(); i += 1) {
            var row = raw[i];
            if (!(row instanceof Dictionary) || !integer(row["id"]) || seen.hasKey(row["id"])) {
                return null;
            }
            seen[row["id"]] = true;
            var period = row["period"];
            var digits = row["digits"];
            var algorithm = row["algorithm"];
            var usable = "totp".equals(row["otp_type"]) && integer(period) && period <= 86400 &&
                (digits == 6 || digits == 8) && ("sha1".equals(algorithm) || "sha256".equals(algorithm));
            var key = usable ? seed(row["secret"]) : null;
            result.add([
                row["id"], name(row["service"], 48), name(row["account"], 48),
                integer(row["group_id"]) ? row["group_id"] : 0,
                key == null ? 0 : digits, key == null ? 0 : period,
                key == null ? "" : algorithm, key
            ]);
        }
        return result;
    }

    function groups(raw) {
        if (!(raw instanceof Array) || raw.size() > LIMIT) { return null; }
        var result = [];
        for (var i = 0; i < raw.size(); i += 1) {
            var row = raw[i];
            if (row instanceof Dictionary && integer(row["id"]) && row["name"] instanceof String) {
                result.add([row["id"], name(row["name"], 48)]);
            }
        }
        return result;
    }
}

(:background)
class SeedSync {
    private var _callback;
    private var _config;
    private var _records;
    private var _serial = 0;
    private var _started = 0;
    private var _pending = false;

    function initialize(callback) { _callback = callback; }

    function cancel() {
        _serial += 1;
        if (_pending) { Communications.cancelAllRequests(); }
        _pending = false;
        _config = null;
        _records = null;
    }

    function start(onlyIfDue) {
        if (_pending) { return false; }
        _config = Vault.settings();
        if (!Vault.active(_config)) { return false; }
        _started = Time.now().value();
        if (onlyIfDue && !Vault.due(Vault.read(_config), _started)) { return false; }
        if (request("/twofaccounts?withSecret=1")) { return true; }
        cancel();
        return false;
    }

    private function request(path) {
        _serial += 1;
        _pending = true;
        try {
            Communications.makeWebRequest(_config[0] + "/api/v1" + path, null, {
                :method => Communications.HTTP_REQUEST_METHOD_GET,
                :responseType => Communications.HTTP_RESPONSE_CONTENT_TYPE_JSON,
                :headers => {"Accept" => "application/json", "Cache-Control" => "no-cache, no-store",
                             "Authorization" => "Bearer " + _config[1]},
                :context => _serial
            }, method(:receive));
        } catch (err) {
            _pending = false;
        }
        return _pending;
    }

    function receive(code, data, serial) {
        if (!_pending || serial != _serial) { return; }
        _pending = false;
        if (_records == null) {
            if (code != 200) { finish(code); return; }
            _records = Vault.accounts(data);
            if (_records == null) {
                finish(data instanceof Array && data.size() > Vault.LIMIT ? -402 : -400);
                return;
            }
            if (!hasGroups()) { save([]); }
            else if (!request("/groups")) { save(null); }
        } else {
            save(code == 200 ? Vault.groups(data) : null);
        }
    }

    private function hasGroups() {
        for (var i = 0; i < _records.size(); i += 1) {
            if (_records[i][3] > 0) { return true; }
        }
        return false;
    }

    private function save(groups) {
        var current = Vault.settings();
        if (!Vault.active(current) || !_config[0].equals(current[0]) || !_config[2].equals(current[2])) {
            finish(-1003);
            return;
        }
        var previous = Vault.read(current);
        if (previous != null && previous["synced"] > _started) { finish(200); return; }
        if (groups == null) { groups = previous == null ? [] : previous["groups"]; }
        try {
            Storage.setValue(Vault.KEY, {"url" => current[0], "identity" => current[2],
                           "synced" => Time.now().value(), "accounts" => _records, "groups" => groups});
        } catch (err) {
            finish(-1000);
            return;
        }
        finish(200);
    }

    private function finish(code) {
        _pending = false;
        _config = null;
        _records = null;
        _callback.invoke(code);
    }
}

(:background)
class DailySeedSync extends System.ServiceDelegate {
    private var _sync;

    function initialize() {
        ServiceDelegate.initialize();
        _sync = new SeedSync(method(:finished));
    }

    function onTemporalEvent() as Void {
        if (!_sync.start(true)) { finished(0); }
    }

    function finished(code) {
        Vault.schedule(true);
        Background.exit(code == 200);
    }
}
