# 2FAuth for Garmin

An unofficial, MIT-licensed Connect IQ app that syncs accounts from your self-hosted 2FAuth instance and generates TOTP codes offline on a Garmin watch. The current build targets the **Forerunner 170 (fr170)**. The project is independent of Garmin and the 2FAuth maintainers.

| Accounts | Selected code | At expiry |
| --- | --- | --- |
| ![Forerunner 170 simulator with synthetic accounts](docs/screenshots/accounts.png) | ![An eight-digit code generated while the fixture is offline](docs/screenshots/offline.png) | ![An expired code hidden by the simulator](docs/screenshots/expired.png) |

## Download

- [v0.2.0, latest](https://github.com/willtheorangeguy/garmin-2fauth/releases/tag/v0.2.0) syncs TOTP seeds, generates codes on the watch and attempts a daily sync. Get `TwoFAuth.prg` and, for PC setup, `TwoFAuth-Windows-Setup.zip`.
- [v0.1.0](https://github.com/willtheorangeguy/garmin-2fauth/releases/tag/v0.1.0) is the historical simulator and transport preview. It uses synthetic credentials only and retrieves codes from the fixture when you open an account.
- The optional `.iq` asset is the development-signed **Store package**. Use the `.prg` for USB installation. These GitHub releases are developer previews. There is no Connect IQ Store listing.

## Read before installing

- **Your watch stores copies of your TOTP seeds.** Anyone who extracts a seed can generate future codes. If a seed may be exposed, replace it at the service that issued it. Revoking the 2FAuth token prevents future syncs and does not invalidate copied seeds. Garmin application storage provides no hardware-backed encryption guarantee documented for this app. The privacy lock hides the active screen.
- **Garmin Connect can forward your bearer token on redirects.** On the iPhone tested, it forwarded the Authorization header to a different HTTPS hostname for HTTP 301, 302, 303, 307 and 308. The app has no documented redirect control. Every sync carries the token. Use the canonical HTTPS URL of a 2FAuth instance you control. [Physical test results](docs/FEASIBILITY.md)
- **Compatibility.** Offline generation supports ordinary six- and eight-digit TOTP with SHA-1 or SHA-256. SHA-512, HOTP, Steam and shared accounts whose seeds 2FAuth withholds are unavailable offline. The preview caps snapshots at 100 account records, subject to lower transport and storage limits. The complete offline path was verified in the simulator. Sideload launch and unauthenticated LAN access were checked on a physical Forerunner 170. Real-token setup and scheduled sync on the physical watch still need verification.

## Install and configure v0.2.0

### 1. Get your 2FAuth credentials

1. Open your 2FAuth instance and go to **Settings → OAuth → Generate a new token**. Copy the token when shown and choose an expiry if offered. Keep the token private. [2FAuth access token instructions](https://docs.2fauth.app/security/authentication/pat/)
2. Use the HTTPS installation address, such as `https://auth.example.net`, `https://auth.example.net:8443`, or `https://services.example.net/2fauth`. The app adds `/api/v1` and preserves the installation path. Use a trusted certificate that matches the hostname.
3. Pair the watch in **Garmin Connect**. For a LAN server, verify its address opens on the phone over home Wi-Fi. On iPhone, enable **Settings → Privacy & Security → Local Network → Garmin Connect** if listed. This resolved error `-300` in the physical LAN test. Tailscale is optional and its relay path has not been verified. [Apple’s Local Network guide](https://support.apple.com/en-ie/102229)

An existing HTTPS reverse proxy can serve 2FAuth as usual. Keep the API on the configured origin, preserve its Authorization header through the proxy, and disable caching of authenticated responses. The watch app connects through Garmin Connect and requires no custom companion app or production middleware.

### 2. Sideload the app

1. Connect the Forerunner 170 by USB and open its internal storage in your file manager.
2. Copy the release's `TwoFAuth.prg` into `GARMIN/APPS`. Keep the filename `TwoFAuth.prg`.
3. Disconnect USB and launch **2FAuth for Garmin** once. This creates the default settings for the sideload.

### 3. Enter the URL and token on Windows

1. Extract the release's `TwoFAuth-Windows-Setup.zip`. Keep its three files together. The helper uses the installed Garmin Connect IQ SDK and Java. The setup archive contains no credentials.
2. Double-click **Configure TwoFAuth.cmd**. Enter the HTTPS URL, an optional instance name, and the token at the hidden prompt. The helper creates `TwoFAuth.SET` next to the launcher.
3. Reconnect the watch by USB. Copy **only** `TwoFAuth.SET` to `GARMIN/APPS/SETTINGS`. Its basename must match the existing PRG. Copying the PRG again can reset the settings.
4. Disconnect USB, open the app with Garmin Connect available on your phone, and let the first sync finish. Delete the PC copy of `TwoFAuth.SET` after transfer. It contains the token and build-default preferences.

The SET file workflow loaded successfully in the simulator. If the settings are still blank on the watch, verify the folder and matching filename and try reopening the app after disconnecting USB. On-watch entry is available under **hold UP → Enter URL and token** if the device supports the native text picker. For a future Store or beta installation, use **Connect IQ → My Device → 2FAuth for Garmin → Settings**. USB sideloads do not expose that Store settings screen. [Garmin sideload settings instructions](https://forums.garmin.com/developer/connect-iq/f/discussion/5382/user-settings-on-development-app-on-actual-device/36200)

## Use the watch app

- Press **UP** or **DOWN** to browse and **START** to view a code. Press **BACK** to return. Touch browsing is available on compatible screens.
- Hold **UP** for groups, favourites, sorting and refresh options. Use **Refresh accounts** for an immediate sync and **Lock app** to close the active view.
- The first sync needs a working phone connection. Account seeds remain available after a failed refresh, and viewing a code uses only the watch clock. A scheduled refresh attempts to run about once a day when the watch and phone allow it.
- Use **Remove account seeds** to delete the saved snapshot and its configuration from the app. Revoke an unused or exposed PAT in 2FAuth. Rotate a service's seed separately if it may have been copied.

| Problem | Check |
| --- | --- |
| Garmin error `-300` or timeout | Open Garmin Connect on the paired phone, check the same HTTPS address from the phone, and grant Local Network access on iPhone for LAN servers. |
| HTTP 401 or 403 during sync | Verify the PAT and its expiry. A request without a PAT can legitimately return 401. |
| Sync returns an unsupported response | Check that `/api/v1` is served by 2FAuth and that any proxy does not send an SSO login page. |
| Code is unavailable | Check the OTP type and algorithm, and whether the token owner can access the account's seed. |
| A code is rejected | Verify the watch clock is accurate and the account seed is current. |
| A large snapshot fails | Up to 100 records are supported in this preview. Garmin request, background memory and storage limits can be lower. |

## Build and test from source

Install the [official Garmin Connect IQ SDK](https://developer.garmin.com/connect-iq/sdk/), add the **fr170** profile in SDK Manager, and install Java and Python 3.10 or later. Windows was used for the release builds. The build script also recognizes the usual Linux and macOS SDK locations. Set `CONNECTIQ_SDK` explicitly if required.

Generate a developer key with **Monkey C: Generate Developer Key** in the VS Code extension. Alternatively, make an ignored `.local` directory and generate a PKCS#8 DER key with OpenSSL:

```sh
openssl genpkey -algorithm RSA -pkeyopt rsa_keygen_bits:4096 -out .local/developer-key.pem
openssl pkcs8 -topk8 -nocrypt -in .local/developer-key.pem -outform DER -out .local/developer-key.der
```

Keep the key outside version control. Use the same key to sign builds that update one another. The script accepts `--key`, `CONNECTIQ_KEY`, or `.local/developer-key.der`.

```text
python scripts/ciq.py doctor
python scripts/ciq.py sideload
python scripts/ciq.py package
python scripts/ciq.py size
python scripts/ciq.py simulator
python scripts/ciq.py test
python -m unittest discover -s tests -p "test_*.py"
docker compose config --quiet
```

The outputs are `build/TwoFAuth.prg`, `build/TwoFAuth-preview.iq`, and `build/TwoFAuth-settings.json`. To use the desktop helper with a source build, place the settings JSON next to the two files in [scripts/sideload-settings](scripts/sideload-settings).

### Synthetic fixture

1. On Windows, run `./scripts/devcert.ps1`. On Linux or macOS, create `.local` and run:
   ```sh
   openssl req -x509 -newkey rsa:2048 -nodes -days 3 -subj '/CN=2FAuth Development Fixture' -addext 'subjectAltName=DNS:localhost,IP:127.0.0.1' -keyout .local/mock-key.pem -out .local/mock-cert.pem
   ```
2. Start `python mock/server.py` or `docker compose up`. The fixture listens at `https://127.0.0.1:9443` and uses the public development token `synthetic-fixture-only`.
3. Open the simulator. Disable **Settings → Use Device HTTPS Requirements** for this local self-signed fixture, run `python scripts/ciq.py fixture`, then restore the simulator's HTTPS setting when finished. Add `--scenario slow`, `--scenario rate`, or `--scenario large` to exercise those cases.
4. Stop the fixture after a successful sync to verify offline generation. Capture synthetic screens via **File → Save Screen Capture** and use **File → View Memory** to inspect runtime memory. To build a synthetic fixture for a paired watch, run `python scripts/ciq.py fixture-sideload --fixture-url https://fixture.example.net` with a trusted HTTPS test host. [Physical relay test steps](docs/DEVELOPMENT.md#paired-iphone-fixture-test)

## Contribute and release

Use synthetic data for screenshots, logs and bug reports. Run the Python fixture tests and Monkey C tests before submitting changes. Never include real settings, credentials or signing keys in commits or release assets. The hosted GitHub Actions job tests the Python fixture and Compose configuration. An optional `garmin-ciq` self-hosted runner builds the watch binaries when `CONNECTIQ_RUNNER_ENABLED` is set to `true`.

For a GitHub release, build the PRG and IQ from the tagged source, use the existing developer key, and include the Windows helper with the matching default settings descriptor and checksums. See [release and Store readiness](docs/RELEASE.md) before uploading anything to the Connect IQ Store.

[Architecture](docs/ARCHITECTURE.md) · [API contract](docs/API.md) · [Physical checklist](docs/COMPATIBILITY.md) · [Threat model](docs/SECURITY.md) · [Privacy policy](PRIVACY.md) · [Contributing](CONTRIBUTING.md)
