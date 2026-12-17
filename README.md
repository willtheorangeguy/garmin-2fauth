<!-- Logo -->
<h1 align="center">2FAuth for Garmin</h1>

<!-- Tagline -->
<h4 align="center">Sync 2FAuth accounts and generate codes offline on a Garmin watch.</h4>

<!-- Badges -->
<div align="center">
  <img alt="issues" src="https://img.shields.io/github/issues/willtheorangeguy/garmin-2fauth">
  <img alt="issues-pr" src="https://img.shields.io/github/issues-pr/willtheorangeguy/garmin-2fauth">
  <img alt="license" src="https://img.shields.io/github/license/willtheorangeguy/garmin-2fauth">
  <img alt="v/release" src="https://img.shields.io/github/v/release/willtheorangeguy/garmin-2fauth">
  <img alt="ci.yml" src="https://github.com/willtheorangeguy/garmin-2fauth/actions/workflows/ci.yml/badge.svg">
  <img alt="docs.yml" src="https://github.com/willtheorangeguy/garmin-2fauth/actions/workflows/docs.yml/badge.svg">
  <img alt="docs-lint.yml" src="https://github.com/willtheorangeguy/garmin-2fauth/actions/workflows/docs-lint.yml/badge.svg">
  <a href="https://williamvdg.me/garmin-2fauth/"><img alt="Documentation" src="https://img.shields.io/badge/docs-online-c33207"></a>
</div>

<!-- Nav -->
<p align="center"><a href="#key-features">Key Features</a> • <a href="#installation">Installation</a> • <a href="#usage">Usage</a> • <a href="#documentation">Documentation</a> • <a href="#support">Support</a> • <a href="#contributing">Contributing</a> • <a href="#license">License</a></p>

An unofficial, MIT-licensed Connect IQ app that syncs accounts from your self-hosted 2FAuth instance and generates TOTP codes offline on a Garmin watch. The current build targets the **Forerunner 170 (fr170)**. The project is independent of Garmin and the 2FAuth maintainers.

![Forerunner 170 simulator with synthetic accounts](docs/screenshots/accounts.png)

## Key Features

- Offline TOTP with SHA-1 and SHA-256
- Manual and scheduled daily sync
- Groups, favourites and sorting
- Privacy lock and code-free Glance

## Read before installing

- **Your watch stores copies of your TOTP seeds.** Anyone who extracts a seed can generate future codes. If a seed may be exposed, replace it at the service that issued it. Revoking the 2FAuth token prevents future syncs and does not invalidate copied seeds. Garmin application storage provides no hardware-backed encryption guarantee documented for this app. The privacy lock hides the active screen.
- **Garmin Connect can forward your bearer token on redirects.** On the iPhone tested, it forwarded the Authorization header to a different HTTPS hostname for HTTP 301, 302, 303, 307 and 308. The app has no documented redirect control. Every sync carries the token. Use the canonical HTTPS URL of a 2FAuth instance you control. [Physical test results](docs/feasibility.md)
- **Compatibility.** Offline generation supports ordinary six- and eight-digit TOTP with SHA-1 or SHA-256. SHA-512, HOTP, Steam and shared accounts whose seeds 2FAuth withholds are unavailable offline. The preview caps snapshots at 100 account records, subject to lower transport and storage limits. The complete offline path was verified in the simulator. Sideload launch and unauthenticated LAN access were checked on a physical Forerunner 170. Real-token setup and scheduled sync on the physical watch still need verification.

## Installation

Follow the [installation guide](docs/installation.md) to sideload the app and configure your token.

## Usage

- Press **UP** or **DOWN** to browse and **START** to view a code. Press **BACK** to return. Touch browsing is available on compatible screens.
- Hold **UP** for groups, favourites, sorting and refresh options. Use **Refresh accounts** for an immediate sync and **Lock app** to close the active view.
- The first sync needs a working phone connection. Account seeds remain available after a failed refresh, and viewing a code uses only the watch clock. A scheduled refresh attempts to run about once a day when the watch and phone allow it.
- Use **Remove account seeds** to delete the saved snapshot and its configuration from the app. Revoke an unused or exposed PAT in 2FAuth. Rotate a service's seed separately if it may have been copied.

## Documentation

[Documentation site](https://williamvdg.me/garmin-2fauth/) · [Documentation index](docs/index.md) · [Installation](docs/installation.md) · [Configuration](docs/configuration.md) · [Troubleshooting](docs/troubleshooting.md)

## Support

Open a [GitHub Discussion](https://github.com/willtheorangeguy/garmin-2fauth/discussions/new) or file an [issue](https://github.com/willtheorangeguy/garmin-2fauth/issues/new/choose).

## Contributing

Contributions welcome. See the org-wide [Contributing Guide](https://github.com/willtheorangeguy/.github/blob/main/CONTRIBUTING.md) and [Code of Conduct](https://github.com/willtheorangeguy/.github/blob/main/CODE_OF_CONDUCT.md).

## License

MIT — see [LICENSE.md](LICENSE.md).
