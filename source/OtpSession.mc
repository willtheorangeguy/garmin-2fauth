import Toybox.Attention;
import Toybox.Cryptography;
import Toybox.Lang;
import Toybox.Time;

class OfflineAccount {
    var id;
    var service;
    var username;
    var group;
    var digits;
    var period;
    var algorithm;
    var seed;

    function initialize(record) {
        id = record[0];
        service = record[1];
        username = record[2];
        if (service.length() == 0) { service = username.length() == 0 ? "Unnamed account" : username; }
        group = record[3];
        digits = record[4];
        period = record[5];
        algorithm = record[6];
        seed = record[7];
    }

    function supported() { return seed != null; }
}

module LocalTotp {
    function decode(seed) {
        var out = new [seed.length() * 5 / 8]b;
        var bits = 0;
        var carry = 0;
        var offset = 0;
        for (var i = 0; i < seed.length(); i += 1) {
            carry = (carry << 5) | Vault.ALPHABET.find(seed.substring(i, i + 1));
            bits += 5;
            if (bits >= 8) {
                bits -= 8;
                out[offset] = (carry >> bits) & 255;
                offset += 1;
                carry &= (1 << bits) - 1;
            }
        }
        return out;
    }

    function hmac(key, value, algo) {
        // SHA-256 is explicitly supported by Garmin's native HMAC API.
        if (algo == Cryptography.HASH_SHA256) {
            var mac = new Cryptography.HashBasedMessageAuthenticationCode({:key => key, :algorithm => algo});
            mac.update(value);
            return mac.digest();
        }
        // RFC 2104 HMAC-SHA-1 uses the SDK's SHA-1 primitive on targets whose
        // native HMAC interface only exposes SHA-256.
        var inner = new Cryptography.Hash({:algorithm => algo});
        var outer = new Cryptography.Hash({:algorithm => algo});
        if (key.size() > 64) {
            var shortening = new Cryptography.Hash({:algorithm => algo});
            shortening.update(key);
            key = shortening.digest();
        }
        var ipad = new [64]b;
        var opad = new [64]b;
        for (var i = 0; i < 64; i += 1) {
            var b = i < key.size() ? key[i] : 0;
            ipad[i] = b ^ 0x36;
            opad[i] = b ^ 0x5c;
        }
        inner.update(ipad);
        inner.update(value);
        outer.update(opad);
        outer.update(inner.digest());
        return outer.digest();
    }

    function generate(account, now) {
        var counter = now.toLong() / account.period;
        var block = new [8]b;
        for (var i = 7; i >= 0; i -= 1) {
            block[i] = (counter & 255).toNumber();
            counter = counter >> 8;
        }
        var algorithm = "sha1".equals(account.algorithm) ? Cryptography.HASH_SHA1 : Cryptography.HASH_SHA256;
        var digest = hmac(decode(account.seed), block, algorithm);
        var offset = digest[digest.size() - 1] & 15;
        var number = ((digest[offset] & 127) << 24) | (digest[offset + 1] << 16) |
                     (digest[offset + 2] << 8) | digest[offset + 3];
        return account.digits == 6 ? (number % 1000000).format("%06d") : (number % 100000000).format("%08d");
    }
}

class LocalCode {
    var text;
    var period;
    var until;

    function initialize(password, step, boundary) {
        var half = password.length() / 2;
        text = password.substring(0, half) + " " + password.substring(half, password.length());
        period = step;
        until = boundary;
    }
}

class OtpSession {
    var account = null;
    var code = null;
    var status = "";
    var busy = false;
    private var _shown = false;

    function start(selected) {
        clear();
        account = selected;
        if (!selected.supported()) {
            status = "Seed unavailable or unsupported account.";
            return;
        }
        request();
    }

    function clear() {
        account = null;
        code = null;
        status = "";
        _shown = false;
    }

    function request() {
        if (account == null || !account.supported()) { return; }
        var now = Time.now().value();
        try {
            var password = LocalTotp.generate(account, now);
            code = new LocalCode(password, account.period, now - now % account.period + account.period);
            if (_shown && Config.flag("vibrate")) {
                Attention.vibrate([new Attention.VibeProfile(30, 90)]);
            }
            _shown = true;
            status = "";
        } catch (e) {
            code = null;
            status = "This watch could not generate the code.";
        }
    }

    function tick() {
        if (code != null && remaining() == 0) {
            code = null;
            status = "Code expired";
            if (Config.flag("autoRefresh")) { request(); }
        }
    }

    function manual() {
        if (remaining() == 0) { request(); }
    }

    function remaining() {
        if (code == null) { return 0; }
        var left = code.until - Time.now().value();
        return left > 0 && left <= code.period ? left * 1000 : 0;
    }
}
