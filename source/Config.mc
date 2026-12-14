import Toybox.Application.Properties;
import Toybox.Application.Storage;
import Toybox.Lang;

module Config {
    const FIXTURE_TOKEN = "synthetic-fixture-only";

    function normalize(value) {
        if (!(value instanceof String)) { return null; }
        var url = Config.trim(value);
        if (url.length() < 9 || url.length() > 512 || !url.substring(0, 8).equals("https://")) { return null; }
        var base = url.substring(8, url.length());
        var slash = base.find("/");
        var authority = slash == null ? base : base.substring(0, slash);
        var host = authority;
        var port = null;
        if (authority.length() == 0) { return null; }
        if ("[".equals(authority.substring(0, 1))) {
            var end = authority.find("]");
            if (end == null || end < 2) { return null; }
            host = authority.substring(1, end);
            if (host.find(":") == null || !allowed(host, "0123456789abcdefABCDEF:.")) { return null; }
            if (end + 1 < authority.length()) {
                if (!":".equals(authority.substring(end + 1, end + 2))) { return null; }
                port = authority.substring(end + 2, authority.length());
            }
        } else {
            var colon = authority.find(":");
            if (colon != null) {
                host = authority.substring(0, colon);
                port = authority.substring(colon + 1, authority.length());
            }
            if (host.length() == 0 || !allowed(host, "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-.")) {
                return null;
            }
            if (host.substring(0, 1).equals(".") || host.find("..") != null) { return null; }
        }
        if (port != null && (!digits(port) || port.length() > 5 || port.toNumber() < 1 || port.toNumber() > 65535)) {
            return null;
        }
        if (slash != null) {
            var path = base.substring(slash, base.length());
            if (!allowed(path, "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._~!$&'()+,;=:@/")) {
                return null;
            }
            if (path.find("/../") != null || path.find("/./") != null || path.length() >= 2 &&
                (path.substring(path.length() - 2, path.length()).equals("/.") ||
                 path.length() >= 3 && path.substring(path.length() - 3, path.length()).equals("/.."))) { return null; }
        }
        while (url.substring(url.length() - 1, url.length()).equals("/")) {
            url = url.substring(0, url.length() - 1);
        }
        return url;
    }

    function trim(value) {
        var first = 0;
        var end = value.length();
        while (first < end && " \r\n\t".find(value.substring(first, first + 1)) != null) { first += 1; }
        while (end > first && " \r\n\t".find(value.substring(end - 1, end)) != null) { end -= 1; }
        return value.substring(first, end);
    }

    function allowed(value, characters) {
        var length = value.length();
        for (var i = 0; i < length; i += 1) {
            if (characters.find(value.substring(i, i + 1)) == null) { return false; }
        }
        return true;
    }

    function digits(value) {
        return value.length() > 0 && allowed(value, "0123456789");
    }

    function validToken(token) {
        return token instanceof String && token.length() > 0 && token.length() <= 4096 &&
            allowed(token, "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789._~+/=-");
    }

    function transportPermits(token) {
        // makeWebRequest exposes no redirect policy or final URL. Keep real PATs out
        // of this preview until the paired phone transports can enforce the boundary.
        return FIXTURE_TOKEN.equals(token);
    }

    function stringSetting(key) {
        var value = Properties.getValue(key);
        return value instanceof String ? value : "";
    }

    function flag(key) {
        return Properties.getValue(key) == true;
    }

    function numberSetting(key, fallback, minimum, maximum) {
        var value = Properties.getValue(key);
        return value instanceof Number && value >= minimum && value <= maximum ? value : fallback;
    }

    function clearCredentials() {
        Properties.setValue("baseUrl", "");
        Properties.setValue("token", "");
        Properties.setValue("instanceName", "");
    }
}

class Preferences {
    private var _scope = "";
    var favourites = {};
    var last = 0;

    function select(scope) {
        if (_scope.equals(scope)) { return; }
        _scope = scope;
        favourites = {};
        last = 0;
        var data = Storage.getValue("selection");
        if (data instanceof Array && data.size() == 3 && scope.equals(data[0]) &&
            data[1] instanceof Dictionary && data[2] instanceof Number) {
            favourites = data[1];
            last = data[2];
        }
    }

    function fav(id) { return favourites.hasKey(id); }

    function toggle(id) {
        if (fav(id)) { favourites.remove(id); }
        else if (favourites.size() < 250) { favourites[id] = true; }
        save();
    }

    function remember(id) {
        if (!Config.flag("remember")) { return; }
        last = id;
        save();
    }

    function save() {
        if (_scope.length() == 0) { return; }
        try { Storage.setValue("selection", [_scope, favourites, last]); }
        catch (e) { /* Preferences remain available for the current run. */ }
    }

    function clear() {
        favourites = {};
        last = 0;
        Storage.deleteValue("selection");
    }

    function detach() {
        _scope = "";
        favourites = {};
        last = 0;
    }
}
