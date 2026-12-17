# Getting started

Use a Forerunner 170, paired Garmin Connect phone, Windows with Java and the Garmin SDK, and a canonical HTTPS 2FAuth instance. Read [security](security.md).

1. Download the PRG and helper from the [v0.2.0 release](https://github.com/willtheorangeguy/garmin-2fauth/releases/tag/v0.2.0).
2. Copy the PRG to `GARMIN/APPS`, disconnect and launch once.
3. Generate a personal access token under **Settings → OAuth** in 2FAuth.
4. Run **Configure TwoFAuth.cmd** and enter the URL and token.
5. Copy `TwoFAuth.SET` to `GARMIN/APPS/SETTINGS` and delete the PC copy.
6. Disconnect and open the app with Garmin Connect available. Select a synced account.

The app stores supported TOTP seeds for offline code generation. Physical authenticated sync and SET transfer remain unverified. See [installation](installation.md) and [configuration](configuration.md).
