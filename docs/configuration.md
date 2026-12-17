# Configuration

1. Build a `fr170` preview PRG using the official SDK. Copy it into `GARMIN/APPS` and disconnect USB.
2. Read the [security disclosure](security.md) before syncing. Open the app and set its canonical HTTPS installation URL and 2FAuth access token in Garmin app settings. For a sideload, hold UP and choose **Enter URL and token** if the watch's native text picker is available. The app keeps those settings for daily sync. The SET workflow or a Store installation may be needed if the watch cannot enter a long token.
3. For simulator testing, use the automatically configured fixture described in [Development](development.md).

## Garmin application settings

The app defines Instance name, HTTPS installation URL and Personal access token. It also defines auto refresh, inactivity lock, order, default group, username display, vibration, countdown warning and remember selection. When installed through the Connect IQ Store, open the app's entry under **My Device** in the Connect IQ mobile app and open **Settings**. Garmin Express can expose settings for supported Store installations. A USB-sideloaded PRG does not get the Store settings screen. [Garmin sideload and settings FAQ](https://forums.garmin.com/developer/connect-iq/w/wiki/4/new-developer-faq)

### Configure a Windows USB sideload

1. Install `TwoFAuth.prg` in `GARMIN/APPS` and open it once on the watch. This lets it create its default settings.
2. Put the SDK build's `TwoFAuth-settings.json` alongside the two files in [scripts/sideload-settings](https://github.com/willtheorangeguy/garmin-2fauth/tree/HEAD/scripts/sideload-settings). Launch **Configure TwoFAuth.cmd** on the PC with the Garmin SDK and Java installed. Enter the URL, an optional name and your access token. The token prompt hides input, and the helper writes a local `TwoFAuth.SET` using Garmin's SDK serializer.
3. Reconnect the watch and copy only `TwoFAuth.SET` to `GARMIN/APPS/SETTINGS`. The settings filename must have the same basename as the installed PRG. Disconnect USB and reopen the app to sync.
4. Delete the extra PC copy of `TwoFAuth.SET` when you are done. It contains your token and sets other preferences to their build defaults. Keep the helper files so you can make a new settings file if needed.

The simulator loaded a file generated with this SDK serializer and synced using its synthetic URL and token. The transfer still needs verification on a physical Forerunner 170. [Garmin forum instructions for sideloaded settings](https://forums.garmin.com/developer/connect-iq/f/discussion/5382/user-settings-on-development-app-on-actual-device/36200)

## Instance shapes

| Deployment | Example installation URL |
| --- | --- |
| Public or existing HTTPS reverse proxy | `https://auth.example.net` |
| Nonstandard port | `https://auth.example.net:8443` |
| Installation under a path | `https://services.example.net/2fauth` |
| Home network with private DNS and trusted TLS | `https://auth.home.example.net` |
| Private DNS over a phone VPN, with trusted TLS | `https://auth.example-tailnet.ts.net` |

Enter the installation root. The client preserves its path and appends `/api/v1`. Use a direct canonical URL with a trusted certificate and avoid redirects. If using an existing reverse proxy, preserve the Authorization header going to 2FAuth, return API responses in JSON, and disable caching for authenticated responses. Browser SSO, SSO landing redirects, split DNS, ACLs, and VPN or local-network permissions can change results. Phone and watch relay success must be verified separately. Tailscale support remains unverified.

On iPhone, go to **Settings → Privacy & Security → Local Network** and enable **Garmin Connect** if it is listed and the instance is on your LAN. This resolved a Garmin network timeout (`-300`) in the physical Forerunner 170 LAN check. [Apple’s Local Network permission guide](https://support.apple.com/en-ie/102229)

## Creating or revoking a PAT

Generate a PAT under **Settings → OAuth → Generate a new token** in 2FAuth. Copy the value when shown and choose a short expiry where offered. Revoke it in the same section if compromised or retired. Use the published fixture token only with the development fixture. Keep real tokens private. On the watch, **Remove account seeds** clears the saved seeds, settings and favourites. [2FAuth token instructions](https://docs.2fauth.app/security/authentication/pat/)

If the app shows a connection error, confirm Garmin Connect is running on the paired phone, check the server URL and certificate, and verify the phone can reach the route. A 401 may indicate an expired, revoked or invalid token. A 429 pauses requests for a minute. After a successful sync, previously imported seeds remain available for local generation if the next sync fails.

## Settings reference

The Windows helper starts with build defaults. Changes made from the watch menu apply to the current configuration.

| Option | Type | Default | Description |
| --- | --- | --- | --- |
| `instanceName` | string | empty | Optional display label |
| `baseUrl` | string | empty | Canonical HTTPS installation root |
| `token` | string | empty | Personal access token (PAT) |
| `autoRefresh` | boolean | true | Automatically refresh the displayed code |
| `lockSeconds` | number | 60 | Inactivity lock, 0, 30, 60 or 120 seconds |
| `sorting` | number | 2 | 0 favourites first, 1 alphabetical, 2 server order |
| `defaultGroup` | number | -2 | Default group selection |
| `usernames` | boolean | true | Show usernames |
| `vibrate` | boolean | false | Enable vibration |
| `warning` | number | 5 | Countdown warning, 1–30 seconds |
| `remember` | boolean | true | Remember selection |
