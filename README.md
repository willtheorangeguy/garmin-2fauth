# 2FAuth for Garmin

An unofficial, MIT-licensed Connect IQ client for generating offline TOTP codes from a self-hosted 2FAuth account on a Garmin watch. The development target is the **Forerunner 170**. This repository and icon are independent of Garmin and the 2FAuth maintainers.

**Developer preview.** Sync downloads underlying TOTP seeds and stores them on your watch so it can generate codes without a phone connection. Install and configure this app only if you accept the risks below.

| Accounts | Selected code | At expiry |
| --- | --- | --- |
| ![Forerunner 170 simulator showing nine accounts](docs/screenshots/accounts.png) | ![Simulator showing an eight-digit code while the synthetic server is offline](docs/screenshots/offline.png) | ![Simulator hiding an expired code](docs/screenshots/expired.png) |

The app supports button and touch browsing, a countdown ring, automatic refresh, six- and eight-digit values, variable periods, groups, favourites, sorting, a Glance and an inactivity privacy lock. The app syncs accounts on setup, attempts a daily refresh, and retains the previous snapshot when a sync fails. Viewing a code makes no network request. Favourites and the last selection use local account IDs. HOTP and Steam accounts are unavailable in the code view.

The intended deployment uses the watch, Garmin Connect on a paired phone, and the user's 2FAuth instance. The watch calls Garmin's `Communications.makeWebRequest` API. There is no separate companion app or production proxy component in this project. [Garmin HTTPS documentation](https://developer.garmin.com/connect-iq/articles/core-topics/HTTPS.html)

## Known security issues

- **Garmin Connect can forward your access token to a different HTTPS hostname.** On our tested iPhone relay, it forwarded the Authorization header on HTTP 301, 302, 303, 307 and 308 redirects. The app cannot control redirects through the Connect IQ API. Each sync carries the token. Use the canonical HTTPS origin for a 2FAuth instance you control. This reduces routine redirects and does not enforce where Garmin sends the header.
- **Your watch keeps a copy of the TOTP seeds.** Someone who extracts one can generate future codes. Revoking the 2FAuth token stops future syncs. Rotate affected seeds at the original services if they may have been exposed. The watch privacy lock clears the active screen. The app uses Garmin application storage and makes no claim of hardware-backed encryption.
- Offline generation currently supports ordinary six- and eight-digit TOTP with SHA-1 or SHA-256. SHA-512, HOTP, Steam, and shared accounts whose seeds the 2FAuth API withholds are unavailable.

[Security details](docs/SECURITY.md) · [Redirect test](docs/FEASIBILITY.md)

## Build and try the preview

Install Garmin's [official SDK and Monkey C tools](https://developer.garmin.com/connect-iq/sdk/), add the Forerunner 170 profile in SDK Manager, and create a developer signing key. Use Python 3.10 or later and a Java runtime compatible with the SDK.

```text
python scripts/ciq.py doctor
python scripts/ciq.py sideload --key PATH_TO_DEVELOPER_KEY.der
python scripts/ciq.py size
```

For a connected watch, copy `build/TwoFAuth.prg` to `GARMIN/APPS` using the mounted Garmin storage or Windows MTP explorer. Disconnect USB and open the app from the watch's apps list. Hold UP to open settings. For the simulator and synthetic HTTPS fixture, follow [Development](docs/DEVELOPMENT.md). For app settings, PAT creation, reverse proxies, private network and Tailscale examples, see [Setup](docs/SETUP.md).

## Project documentation

- [Architecture](docs/ARCHITECTURE.md) and [2FAuth API contract](docs/API.md)
- [Device compatibility and manual test checklist](docs/COMPATIBILITY.md)
- [Development and simulator checks](docs/DEVELOPMENT.md)
- [Security and threat model](docs/SECURITY.md) and [privacy policy](PRIVACY.md)
- [Release and Store readiness](docs/RELEASE.md) and [contributing](CONTRIBUTING.md)
