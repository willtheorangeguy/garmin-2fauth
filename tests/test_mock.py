import http.client
import json
import threading
import unittest

from mock.server import ACCOUNTS, REDIRECT_CODES, Handler, ThreadingHTTPServer, TOKEN


class FixtureTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.server = ThreadingHTTPServer(("127.0.0.1", 0), Handler)
        cls.worker = threading.Thread(target=cls.server.serve_forever, daemon=True)
        cls.worker.start()

    @classmethod
    def tearDownClass(cls):
        cls.server.shutdown()
        cls.server.server_close()
        cls.worker.join()

    def request(self, path, token=TOKEN):
        connection = http.client.HTTPConnection(*self.server.server_address, timeout=2)
        try:
            headers = {"Authorization": "Bearer " + token} if token is not None else {}
            connection.request("GET", path, headers=headers)
            response = connection.getresponse()
            return response.status, response.read()
        finally:
            connection.close()

    def test_metadata_and_groups(self):
        code, body = self.request("/api/v1/twofaccounts?withSecret=0")
        accounts = json.loads(body)
        self.assertEqual(code, 200)
        self.assertEqual(len(accounts), len(ACCOUNTS))
        for account in accounts:
            self.assertNotIn("secret", account)
            self.assertNotIn("otp", account)
        self.assertEqual(self.request("/api/v1/groups")[0], 200)
        subset = json.loads(self.request("/api/v1/groups/2/twofaccounts?withSecret=0")[1])
        self.assertEqual([item["id"] for item in subset], [4, 5])

    def test_selected_code_and_hotp(self):
        path = "/api/v1/twofaccounts/{}?withSecret=0&withOtp=1"
        code = json.loads(self.request(path.format(6))[1])
        self.assertEqual(code["otp"]["password"], "00421937")
        self.assertEqual(json.loads(self.request(path.format(7))[1])["period"], 45)
        self.assertNotIn("otp", json.loads(self.request(path.format(9))[1]))
        self.assertEqual(self.request("/api/v1/twofaccounts?withOtp=0")[0], 400)
        status, body = self.request("/api/v1/twofaccounts?withSecret=1")
        self.assertEqual(status, 200)
        records = json.loads(body)
        self.assertIn("secret", records[0])
        self.assertNotIn("otp", records[0])
        self.assertNotIn("secret", records[-1])

    def test_synthetic_redirect(self):
        origin = "https://fixture.other.test:8443"
        self.server.redirect_origin = origin
        self.server.redirect_status = 307
        self.addCleanup(setattr, self.server, "redirect_origin", None)
        path = "/api/v1/twofaccounts?withSecret=0"
        connection = http.client.HTTPConnection(*self.server.server_address, timeout=2)
        try:
            connection.request("GET", path, headers={"Authorization": "Bearer " + TOKEN})
            response = connection.getresponse()
            self.assertEqual(response.status, 307)
            self.assertEqual(response.getheader("Location"), origin + "/redirect-sink")
            self.assertTrue(json.loads(response.read())["redirect"])
        finally:
            connection.close()
        self.assertEqual(self.request(path, None)[0], 401)
        for token, expected in ((None, "Header absent"), (TOKEN, "Header forwarded")):
            code, body = self.request("/redirect-sink", token)
            self.assertEqual(code, 200)
            self.assertEqual(json.loads(body)[0]["service"], expected)

    def test_relay_probe(self):
        origin = "https://fixture.other.test"
        self.server.redirect_origin = origin
        self.addCleanup(setattr, self.server, "redirect_origin", None)
        status, body = self.request("/probe/baseline")
        self.assertEqual(status, 200)
        self.assertEqual(json.loads(body), {"probe": "baseline", "authorization_received": True})
        self.assertEqual(self.request("/probe/baseline", None)[0], 401)
        for code in REDIRECT_CODES:
            with self.subTest(code=code):
                connection = http.client.HTTPConnection(*self.server.server_address, timeout=2)
                try:
                    connection.request("GET", f"/probe/redirect/{code}",
                                       headers={"Authorization": "Bearer " + TOKEN})
                    response = connection.getresponse()
                    self.assertEqual(response.status, code)
                    self.assertEqual(response.getheader("Location"), f"{origin}/probe/sink/{code}")
                    response.read()
                finally:
                    connection.close()
                for token in (None, TOKEN):
                    status, body = self.request(f"/probe/sink/{code}", token)
                    self.assertEqual(status, 200)
                    self.assertEqual(json.loads(body), {"probe": str(code),
                                                        "authorization_received": token is not None})

    def test_failure_fixtures(self):
        path = "/{}/api/v1/twofaccounts?withSecret=0"
        for scenario, status in (("revoked", 401), ("rate", 429), ("error", 503)):
            self.assertEqual(self.request(path.format(scenario))[0], status)
        self.assertEqual(self.request(path.format(""), "invalid")[0], 401)
        self.assertEqual(json.loads(self.request(path.format("empty"))[1]), [])
        self.assertEqual(len(json.loads(self.request(path.format("large"))[1])), 1000)
        with self.assertRaises(json.JSONDecodeError):
            json.loads(self.request(path.format("malformed"))[1])


if __name__ == "__main__":
    unittest.main()
