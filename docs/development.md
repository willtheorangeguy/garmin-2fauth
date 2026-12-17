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
| default | Local six- and eight-digit values, duplicate service names, custom periods, groups, and unsupported HOTP |
| `invalid`, `revoked`, `disconnect`, `rate`, `error` | Understandable error text and cooldown |
| `empty`, `large`, `malformed`, `sensitive` | Empty collection, transport limit or cap, invalid body, and field allowlisting |
| `slow` | Observe the initial sync state and previously synced accounts while the server is slow |
| `redirect` | Synthetic transport investigation only. The sink reports only header presence. A simulator outcome does not establish phone behavior. |

For memory measurement, open **File → View Memory** or read the simulator status bar. Capture the watch screen with **File → Save Screen Capture**. Never put actual authentication data in screenshots or debug logs.

### Paired iPhone fixture test

Build a separate fixture PRG for a trusted HTTPS origin reachable from the iPhone. Its settings contain the fixture URL and the public synthetic token. The usual preview settings and app identity are separate.

```text
python scripts/ciq.py fixture-sideload --fixture-url https://fixture.example.net
```

1. Serve the development fixture over trusted HTTPS. If an HTTPS terminator is already available, it can forward to `python mock/server.py --plain-http` on loopback. Open Garmin Connect on the paired iPhone, sideload `build/fixture/TwoFAuthRelay.prg` and open **2FAuth Relay Test**. Confirm the initial list shows nine synthetic accounts, then open GitHub to check local generation from the synced synthetic seed.
2. Run a second HTTPS listener as the sink. Restart the source fixture with `--redirect-origin https://sink.example.net --redirect-status 302` alongside its original arguments. Repeat from the watch by reopening the fixture app or using **Refresh accounts**. The source logs that it received the synthetic header. The sink shows **Header absent** or **Header forwarded** in the response and logs only the presence of the header.
3. Treat no sink hit as inconclusive until the sink's reachability and the source's redirect response are independently verified. Repeat for the redirect codes and origin combinations in the [physical test checklist](compatibility.md). Two ports on one hostname test a change of origin. A separate hostname is necessary to test a redirect to a different host.

## Verification on Windows

- The offline preview is built with SDK 9.2.0 for `fr170`. Monkey C tests exercise RFC 6238 SHA-1 and SHA-256 vectors, leading zeros, variable periods, seed allowlisting and the daily due rule. The Python fixture tests exercise the account contract, synthetic seed import and redirect controls.
- The simulator imported nine synthetic account records. With the local HTTPS fixture stopped, it displayed and rotated an eight-digit code from its stored snapshot. After restarting the app while the fixture was down, the same account list loaded and a selected code was generated. The simulator showed approximately 33.2 kB used on that screen.
- Scheduled background sync and account configuration on the physical watch remain on the [device checklist](compatibility.md).
- Docker Compose configuration validation and the direct Python fixture were used on Windows.

The mock exposes a published synthetic RFC test seed. Use only fixture values in simulator screenshots and HTTP diagnostics.
