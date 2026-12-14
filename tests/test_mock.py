import http.client
import json
import threading
import unittest

from mock.server import ACCOUNTS, Handler, ThreadingHTTPServer, TOKEN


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
            connection.request("GET", path, headers={"Authorization": "Bearer " + token})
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
        self.assertEqual(self.request("/api/v1/twofaccounts?withSecret=1")[0], 400)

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
