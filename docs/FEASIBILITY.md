# Feasibility

## Target and transport

The Windows workstation has SDK 9.2.0 and the Garmin Forerunner 170 device profile. The exact target is `fr170` and the Music variant is `fr170m`. The installed profile reports API 6.0.3 for the inspected part and the official reference groups the device under API 6.0. The screen is a 390 × 390 round 16-bit AMOLED with touch and five buttons. The SDK profile allocates 786,432 bytes to a device app and 65,536 bytes to its Glance. Garmin documents a 32 KB limit per Storage value. [Device profile](https://developer.garmin.com/connect-iq/device-reference/fr170/) · [Persistence](https://developer.garmin.com/connect-iq/articles/core-topics/Persisting_Data.html)

A foreground device app can use `Communications.makeWebRequest` with Garmin Connect as the phone relay. The SDK documents HTTPS, callback errors for transfers exceeding transport/memory limits, response modes, and cancellation. It exposes no documented redirect policy, response-header inspection, final URL, or TLS pinning option. Garmin community reports show different redirect behavior over time. No fixed foreground request rate is assumed. [REST requests](https://developer.garmin.com/connect-iq/articles/core-topics/HTTPS.html) · [Communications API](https://developer.garmin.com/connect-iq/api-docs/Toybox/Communications.html) · [Redirect report](https://forums.garmin.com/developer/connect-iq/i/bug-reports/redirect-behavior-for-makewebrequest)

Private LAN and Tailscale routing depend on the actual phone relay, DNS, VPN policy, and certificate trust. Garmin's API reference does not guarantee either route. Even a URL that works in a phone browser needs testing in Garmin Connect. Private destinations are not advertised as verified.

## API and credentials

The upstream latest YAML identified itself as 1.10.0 when inspected. Account and group collections are top-level arrays. The original server-generated preview used the single-account resource, which supports a TOTP-only expansion with `withOtp=1`, which the upstream implementation gates against HOTP at request time. Omit `withOtp` entirely on list requests because the upstream condition can treat the parameter's presence as opt-in. The original preview explicitly sent `withSecret=0`. The offline preview requests the seed-bearing collection as described in [API](API.md). [OpenAPI](https://github.com/Bubka/2FAuth-API/blob/main/2fauth-api-latest.yaml) · [Account resource](https://github.com/Bubka/2FAuth/blob/master/app/Api/v1/Resources/TwoFAccountReadResource.php)

Garmin's documented persistent app properties can be edited by its settings clients. Current documentation provides no hardware-bound vault or confidentiality guarantee for settings through the entire synchronization and sideload path. Garmin's developer FAQ describes the sideload SET file approach. The standard phone settings UI should be verified using an authorized Store beta. [Garmin developer FAQ](https://forums.garmin.com/developer/connect-iq/w/wiki/4/new-developer-faq) · [App settings](https://developer.garmin.com/connect-iq/core-topics/properties-and-app-settings/)


## Observed results

The simulator received HTTP 200 and a native Monkey C Array with nine records for the authenticated account list. A native Dictionary arrived for the selected account. The same list also arrived as a String when text response mode was requested. Native JSON mode is sufficient on the installed simulator and avoids a separate parser. This does not establish support on each Garmin Connect mobile transport.

With the simulator's strict device HTTPS setting on, the local self-signed certificate resulted in -1001. The HTTPS test succeeded after relaxing that simulator-only TLS check. The simulator's initial cross-host redirect probe was inconclusive.

On December 15, 2026, a physical `fr170` paired with Garmin Connect on an iPhone followed HTTPS redirects to a different hostname for HTTP **301, 302, 303, 307 and 308**. The source control received the synthetic Authorization header and the direct sink control received none. For all five redirects, the sink recorded that Authorization was present. Both hosts had valid trusted TLS certificates. This finding applies to the tested iPhone relay. The test used no real 2FAuth credentials. The SDK offers no documented redirect control. The offline release preview discloses the observed behavior because each seed sync sends a personal access token.

The official compiler produced a device app and Glance. The UI uses native vector fonts, rounded rectangles, arcs, input delegates and text areas. The watch app was visible in the Forerunner 170 simulator. The physical Forerunner 170 opened the sideloaded preview. A separate LAN diagnostic initially timed out, then reached the user's private HTTPS 2FAuth instance through the paired iPhone after Garmin Connect received Local Network access. The diagnostic sent no authorization header. Sideload settings and the native text picker are on the manual checklist.

An app-only privacy lock is implemented. A PIN and multi-instance vault are deferred. Mobile settings sync, authenticated seed sync and scheduled background behavior on the physical watch, additional network routes, Tailscale and Store review remain open.
