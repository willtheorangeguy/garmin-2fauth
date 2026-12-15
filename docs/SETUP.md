# Setup

1. Build a `fr170` preview PRG using the official SDK. Copy it into `GARMIN/APPS` and disconnect USB.
2. Read the [security disclosure](../README.md#known-security-issues) before syncing. Open the app and set its canonical HTTPS installation URL and 2FAuth access token in Garmin app settings. For a sideload, hold UP and choose **Enter URL and token** if the watch's native text picker is available. The app keeps those settings for daily sync. The SET workflow or a Store installation may be needed if the watch cannot enter a long token.
3. For simulator testing, use the automatically configured fixture described in [Development](DEVELOPMENT.md).

## Garmin application settings

The app defines Instance name, HTTPS installation URL and Personal access token. It also defines auto refresh, inactivity lock, order, default group, username display, vibration, countdown warning and remember selection. When installed through the Connect IQ Store, open the app's entry under **My Device** in the Connect IQ mobile app and open **Settings**. Garmin Express can expose settings for supported Store installations. A USB-sideloaded PRG commonly lacks this UI. Garmin describes using a simulator-generated SET file with the same basename under `GARMIN/APPS/SETTINGS`. This workflow and native text entry remain on the physical verification checklist. [Garmin sideload and settings FAQ](https://forums.garmin.com/developer/connect-iq/w/wiki/4/new-developer-faq)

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
