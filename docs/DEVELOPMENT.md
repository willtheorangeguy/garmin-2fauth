# Development

## SDK and signing

Use the official Garmin SDK Manager and install SDK 9.2.0 or a compatible newer SDK and the `fr170` device profile. Install Python 3.10+ and Java. The script reads the active SDK path from usual SDK Manager config locations on Windows, Linux and macOS. Set `CONNECTIQ_SDK` if it cannot find your installation. Windows was verified. Linux and macOS build paths are provided but remain untested here. [Garmin SDK installation](https://developer.garmin.com/connect-iq/sdk/)

Create a signing key through **Monkey C: Generate Developer Key** in the VS Code extension, or use OpenSSL:

```sh
mkdir -p .local
openssl genpkey -algorithm RSA -pkeyopt rsa_keygen_bits:4096 -out .local/developer-key.pem
openssl pkcs8 -topk8 -nocrypt -in .local/developer-key.pem -outform DER -out .local/developer-key.der
```

On Windows, use `New-Item -ItemType Directory -Force .local` in place of `mkdir -p` and OpenSSL from your PATH or Git for Windows. The build takes `--key`, `CONNECTIQ_KEY`, or the ignored local DER file. Keep private keys outside artifacts and preserve the same production developer key for updates. [Garmin signing](https://developer.garmin.com/connect-iq/connect-iq-basics/getting-started/)

| Command | Output |
| --- | --- |
| `python scripts/ciq.py doctor` | SDK and compiler version |
| `python scripts/ciq.py build` | Development PRG under `build/` |
| `python scripts/ciq.py simulator` | Start the official Simulator |
| `python scripts/ciq.py sim` | Build and launch into a running Simulator |
| `python scripts/ciq.py sideload` | Release-mode `build/TwoFAuth.prg` |
| `python scripts/ciq.py package` | Signed `build/TwoFAuth-preview.iq` |
| `python scripts/ciq.py size` | Artifact sizes |
| `python scripts/ciq.py test` | Compile and run SDK tests on a running Simulator |
| `python -m unittest discover -s tests -p 'test_*.py'` | Python fixture contract tests |

## Synthetic fixture

1. On Windows run `./scripts/devcert.ps1`. On Linux/macOS run the following from the repository:
   ```sh
   mkdir -p .local
   openssl req -x509 -newkey rsa:2048 -nodes -days 3 -subj '/CN=2FAuth Development Fixture' \
     -addext 'subjectAltName=DNS:localhost,IP:127.0.0.1' \
     -keyout .local/mock-key.pem -out .local/mock-cert.pem
   ```
2. Run `docker compose up` or `python mock/server.py` in a separate terminal. Both bind port 9443 locally by default. The simulator fixture URI is `https://127.0.0.1:9443`.
3. Launch the official Simulator from SDK tools or **Monkey C: Start Simulator**. For the short-lived self-signed fixture, temporarily uncheck **Settings → Use Device HTTPS Requirements**. The app still uses an HTTPS URL. Re-enable strict mode after the fixture run.
4. Run `python scripts/ciq.py fixture` to build and run a separate application identity with synthetic defaults. For a scenario, add `--scenario zeros`, `--scenario slow` or a different scenario below. The fixture compiler inputs are generated under `.local/`. The regular application starts with empty instance settings.
5. For the app settings editor, launch with the official Monkey C VS Code debugger so it can pass the compiler's generated settings descriptor. The Windows simulator reported **No settings file available for this app** in local settings-editor tests. The fixture command supplies development settings without the editor, and phone settings sync remains a separate test.

| Base-path scenario | What to check |
| --- | --- |
| default, `zeros` | Selected six-digit and eight-digit values with leading zeroes, duplicate service names, custom periods, groups and HOTP |
| `invalid`, `revoked`, `disconnect`, `rate`, `error` | Understandable error text and cooldown |
| `empty`, `large`, `malformed`, `sensitive` | Empty collection, transport limit or cap, invalid body, and field allowlisting |
| `switch`, `slow`, `expired`, `skew` | Select and back out while pending, stale callbacks, expired boundary, invalid clock |
| `redirect` | Synthetic transport investigation only. The sink reports only header presence. A simulator outcome does not establish phone behavior. |

For memory measurement, open **File → View Memory** or read the simulator status bar. Capture the watch screen with **File → Save Screen Capture**. Never put actual authentication data in screenshots or debug logs.

## Verification on Windows

- SDK 9.2.0 compiled and signed the Forerunner 170 PRG and preview IQ package.
- SDK tests cover URL normalization and transport gating, parser allowlisting, expiry and clock skew, and selected account validation. Fixture tests cover metadata, groups, leading zeros, HOTP suppression, and error scenarios.
- The simulator fixture received the authenticated list and selected-account requests. JSON arrays and objects decoded in native JSON mode. Glance mode opened and showed phone status without generating an HTTP request. The visual checks captured a live code, expiry hiding and a later automatic request. Simulated DOWN and START buttons opened Google and the eight-digit Example Bank account, preserving leading zeros.
- Simulator status bar samples were approximately 29.3 kB at onboarding, 31.8 kB with nine accounts and 32.1 kB with a live eight-digit code, out of 763.6 kB displayed. The code-free Glance used 6.6 kB of 59.9 kB displayed. These are screen-state measurements from the development fixture, not peak values or physical-watch measurements.
- The Compose file passed configuration validation. Docker Desktop's Linux daemon was unavailable on this workstation, so the actual HTTPS fixture ran directly with Python.
