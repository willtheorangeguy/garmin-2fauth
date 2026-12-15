import Toybox.Lang;
import Toybox.Test;

(:test)
function testUrl(logger) as Boolean {
    Test.assertEqual("https://example.test:8443/2fauth", Config.normalize(" https://example.test:8443/2fauth/ "));
    Test.assertEqual("https://[fd00::1]:8443/a", Config.normalize("https://[fd00::1]:8443/a"));
    Test.assert(null == Config.normalize("http://example.test"));
    Test.assert(null == Config.normalize("https://example.test@elsewhere.test"));
    Test.assert(null == Config.normalize("https://example.test/?token=bad"));
    Test.assert(null == Config.normalize("https://example.test/a/../b"));
    Test.assert(null == Config.normalize("https://example.test:99999"));
    Test.assertEqual(false, Config.validToken("synthetic\r\nHost: other"));
    return true;
}

(:test)
function testAccountImport(logger) as Boolean {
    var key = "GEZDGNBVGY3TQOJQGEZDGNBVGY3TQOJQ";
    var input = [{"id" => 7, "service" => "Example", "account" => "User",
        "otp_type" => "totp", "digits" => 8, "algorithm" => "sha1", "period" => 45,
        "secret" => key, "group_id" => null, "unwanted" => "discard"},
        {"id" => 9, "otp_type" => "hotp", "digits" => 6, "secret" => key},
        {"id" => 10, "otp_type" => "totp", "digits" => 6, "algorithm" => "sha1", "period" => 30}];
    var rows = Vault.accounts(input);
    Test.assertEqual(3, rows.size());
    Test.assertEqual(8, rows[0].size());
    Test.assertEqual(0, rows[0][3]);
    Test.assertEqual(45, rows[0][5]);
    Test.assertEqual(key, rows[0][7]);
    Test.assert(null == rows[1][7]);
    Test.assert(null == rows[2][7]);
    Test.assert(null == Vault.accounts([input[0], input[0]]));
    Test.assert(null == Vault.accounts({"data" => []}));
    Test.assert(null == Vault.seed("MZ======"));
    Test.assertEqual("MY", Vault.seed("my======"));
    return true;
}

(:test)
function testRfc6238(logger) as Boolean {
    var sha1 = new OfflineAccount([1, "Example", "", 0, 8, 30, "sha1",
        "GEZDGNBVGY3TQOJQGEZDGNBVGY3TQOJQ"]);
    var sha256 = new OfflineAccount([2, "Example", "", 0, 8, 30, "sha256",
        "GEZDGNBVGY3TQOJQGEZDGNBVGY3TQOJQGEZDGNBVGY3TQOJQGEZA"]);
    Test.assertEqual("94287082", LocalTotp.generate(sha1, 59));
    Test.assertEqual("07081804", LocalTotp.generate(sha1, 1111111109));
    Test.assertEqual("46119246", LocalTotp.generate(sha256, 59));
    Test.assertEqual("68084774", LocalTotp.generate(sha256, 1111111109));
    sha1.digits = 6;
    Test.assertEqual("287082", LocalTotp.generate(sha1, 59));
    sha1.period = 45;
    Test.assertEqual(LocalTotp.generate(sha1, 45), LocalTotp.generate(sha1, 89));
    Test.assert(!LocalTotp.generate(sha1, 89).equals(LocalTotp.generate(sha1, 90)));
    return true;
}

(:test)
function testDailySync(logger) as Boolean {
    Test.assert(Vault.due(null, 1000));
    var state = {"synced" => 1000};
    Test.assert(!Vault.due(state, 1000 + 86399));
    Test.assert(Vault.due(state, 1000 + 86400));
    Test.assert(Vault.due(state, 990));
    return true;
}
