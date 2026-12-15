# Device compatibility

Only the **Forerunner 170** (`fr170`) is in the manifest. The simulator profile was SDK 9.2.0 and reported firmware API 6.0.3. A physical Forerunner 170 successfully opened the sideloaded app and reached a private HTTPS 2FAuth instance through Garmin Connect on an iPhone after Local Network access was enabled. The LAN check sent no credentials.

| Candidate | Local SDK profile | Status |
| --- | --- | --- |
| Forerunner 170 Music | `fr170m`, API 6.0.3, 390 px round | Matching layout class. Needs a target build and test. |
| Forerunner 570 42 mm | `fr57042mm`, API 6.0.3, 390 px round | Candidate. |
| fēnix 8 47 mm | `fenix847mm`, API 6.0.3, 454 px round | Candidate. |
| Venu 4 41 mm and vívoactive 6 | `venu441mm`, `vivoactive6`, API 6.0.3, 390 px round | Candidates. |
| Forerunner 165 and 265, epix Gen 2, Venu 3, vívoactive 5 | API 5.2 profiles | Require a lower API floor and a separate feature and transport review. |
| Instinct 3 AMOLED 45 mm | `instinct3amoled45mm`, installed profile API 6.0.2, 390 px round | Below the current API floor. Solar variants need separate UI evaluation. |

Source for model profiles and screen classes. [Garmin compatible devices](https://developer.garmin.com/connect-iq/compatible-devices) · [Garmin Device Reference](https://developer.garmin.com/connect-iq/device-reference/)

## Physical Forerunner 170 checklist

- [x] Sideload the PRG, disconnect USB and open it.
- [ ] Confirm START, BACK, UP, DOWN, long UP and touch on the physical watch.
- [ ] Try the native text-picker session setup with a synthetic token. Check paste/length limits before considering real PAT entry.
- [ ] Test sideload SET settings. Verify Store settings round trip separately with an expressly authorized beta.
- [x] Verify an unauthenticated 2FAuth API request over private LAN HTTPS from the Forerunner 170 paired to an iPhone. Enable Garmin Connect's Local Network permission when iOS blocks the request.
- [ ] Synchronize synthetic account seeds through the paired phone. Verify public and private routes and Tailscale as applicable. Repeat on Android and iOS before claiming both.
- [x] Measure cross-host HTTPS redirects on the physical Forerunner 170 paired with an iPhone. The sink received the synthetic Authorization header for 301, 302, 303, 307 and 308. This fails the release requirement. [Feasibility results](FEASIBILITY.md)
- [ ] Re-run redirect checks against any proposed safe transport, including cross-host and port changes, HTTPS to HTTP, and chained redirects.
- [ ] Check groups, duplicate usernames, favourites, leading zeroes, eight digits, a nonstandard period, and HOTP suppression. Compare a selected local code to an independent RFC 6238 implementation using the synthetic seed and current time.
- [ ] Unpair phone or take the server offline while a code is active. Check local code rotation, expiry hiding, back/lock cleanup, and Glance privacy. Reopen the app offline to verify the snapshot survives restart.
- [ ] Leave the app closed for a scheduled sync. Verify a change is visible on the next open, and repeat with Garmin Connect unavailable to confirm the prior snapshot remains usable.
- [ ] Check renderer behavior when the screen dims, on return from an interruption, and for a `large` account list.
