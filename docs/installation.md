# Installation

Forerunner 170, Garmin Connect, trusted HTTPS 2FAuth server, Windows with Java and SDK. Read [security](security.md).

## Download

- [v0.2.0, latest](https://github.com/willtheorangeguy/garmin-2fauth/releases/tag/v0.2.0) syncs TOTP seeds, generates codes on the watch and attempts a daily sync. Get `TwoFAuth.prg` and, for PC setup, `TwoFAuth-Windows-Setup.zip`.
- [v0.1.0](https://github.com/willtheorangeguy/garmin-2fauth/releases/tag/v0.1.0) is the historical simulator and transport preview. It uses synthetic credentials only and retrieves codes from the fixture when you open an account.
- The optional `.iq` asset is the development-signed **Store package**. Use the `.prg` for USB installation. These GitHub releases are developer previews. There is no Connect IQ Store listing.

## Install and configure

### Get your 2FAuth credentials

1. Open your 2FAuth instance and go to **Settings → OAuth → Generate a new token**. Copy the token when shown and choose an expiry if offered. Keep the token private. [2FAuth access token instructions](https://docs.2fauth.app/security/authentication/pat/)
2. Use the HTTPS installation address, such as `https://auth.example.net`, `https://auth.example.net:8443`, or `https://services.example.net/2fauth`. The app adds `/api/v1` and preserves the installation path. Use a trusted certificate that matches the hostname.
3. Pair the watch in **Garmin Connect**. For a LAN server, verify its address opens on the phone over home Wi-Fi. On iPhone, enable **Settings → Privacy & Security → Local Network → Garmin Connect** if listed. This resolved error `-300` in the physical LAN test. Tailscale is optional and its relay path has not been verified. [Apple’s Local Network guide](https://support.apple.com/en-ie/102229)

An existing HTTPS reverse proxy can serve 2FAuth as usual. Keep the API on the configured origin, preserve its Authorization header through the proxy, and disable caching of authenticated responses. The watch app connects through Garmin Connect and requires no custom companion app or production middleware.

### Sideload the app

1. Connect the Forerunner 170 by USB and open its internal storage in your file manager.
2. Copy the release's `TwoFAuth.prg` into `GARMIN/APPS`. Keep the filename `TwoFAuth.prg`.
3. Disconnect USB and launch **2FAuth for Garmin** once. This creates the default settings for the sideload.

### Enter the URL and token on Windows

1. Extract the release's `TwoFAuth-Windows-Setup.zip`. Keep its three files together. The helper uses the installed Garmin Connect IQ SDK and Java. The setup archive contains no credentials.
2. Double-click **Configure TwoFAuth.cmd**. Enter the HTTPS URL, an optional instance name, and the token at the hidden prompt. The helper creates `TwoFAuth.SET` next to the launcher.
3. Reconnect the watch by USB. Copy **only** `TwoFAuth.SET` to `GARMIN/APPS/SETTINGS`. Its basename must match the existing PRG. Copying the PRG again can reset the settings.
4. Disconnect USB, open the app with Garmin Connect available on your phone, and let the first sync finish. Delete the PC copy of `TwoFAuth.SET` after transfer. It contains the token and build-default preferences.

The SET file workflow loaded successfully in the simulator. If the settings are still blank on the watch, verify the folder and matching filename and try reopening the app after disconnecting USB. On-watch entry is available under **hold UP → Enter URL and token** if the device supports the native text picker. For a future Store or beta installation, use **Connect IQ → My Device → 2FAuth for Garmin → Settings**. USB sideloads do not expose that Store settings screen. [Garmin sideload settings instructions](https://forums.garmin.com/developer/connect-iq/f/discussion/5382/user-settings-on-development-app-on-actual-device/36200)

## Verify installation

Open the app with Garmin Connect available. Successful sync displays accounts. Select an account to view its code.

## Upgrade and uninstall

Use the same signing key for updates. Choose **Remove account seeds** before removing the PRG and revoke the token in 2FAuth when retiring the installation.
