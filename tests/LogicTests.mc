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
    Test.assertEqual(false, Config.transportPermits("real-token-placeholder"));
    return true;
}

(:test)
function testAccountAllowlist(logger) as Boolean {
    var rows = ResponseParser.accounts([{"id" => 7, "service" => "Example", "account" => "User",
        "otp_type" => "totp", "digits" => 8, "secret" => "synthetic", "group_id" => null}]);
    Test.assertEqual(1, rows.size());
    Test.assertEqual(0, rows[0].group);
    Test.assertEqual(true, rows[0].supported());
    Test.assert(null == ResponseParser.accounts({"data" => []}));
    var unsupported = new Account({"id" => 9, "otp_type" => "hotp", "digits" => 6});
    Test.assertEqual(false, unsupported.supported());
    return true;
}

(:test)
function testOtpBoundaries(logger) as Boolean {
    var code = OtpWindow.create("00123456", 45, 101, 1000, 2500, 102);
    Test.assertEqual("0012 3456", code.text);
    Test.assertEqual(31500, code.remainingMillis(2500, 102));
    Test.assertEqual(0, code.remainingMillis(34000, 134));
    Test.assertEqual(0, code.remainingMillis(33300, 135));
    Test.assertEqual(:expired, OtpWindow.create("001234", 30, 119, 1000, 1001, 119));
    Test.assertEqual(:clock, OtpWindow.create("001234", 30, 101, 1000, 2500, 191));
    return true;
}

(:test)
function testSelectedOtp(logger) as Boolean {
    var account = new Account({"id" => 5, "otp_type" => "totp", "digits" => 6});
    var response = {"id" => 5, "otp_type" => "totp", "period" => 30,
        "otp" => {"password" => "001234", "generated_at" => 103, "next_password" => "123456"}};
    var value = ResponseParser.otp(response, account, 1000, 1200, 103);
    Test.assertEqual("001 234", value.text);
    response["otp_type"] = "hotp";
    Test.assertEqual(:type, ResponseParser.otp(response, account, 1000, 1200, 103));
    response["id"] = 99;
    Test.assertEqual(:invalid, ResponseParser.otp(response, account, 1000, 1200, 103));
    return true;
}
