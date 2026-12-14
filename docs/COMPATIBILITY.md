# Device compatibility

Only the **Forerunner 170** (`fr170`) is in the manifest. The simulator profile was SDK 9.2.0 and reported firmware API 6.0.3. Windows enumerated the physical watch as an MTP device. Installation and the paired Garmin Connect relay remain untested on the physical watch.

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

- [ ] Sideload the PRG, disconnect USB and open it. Confirm START, BACK, UP, DOWN, long UP and touch on the first app screen.
- [ ] Try the native text-picker session setup with a synthetic token. Check paste/length limits before considering real PAT entry.
- [ ] Test sideload SET settings. Verify Store settings round trip separately with an expressly authorized beta.
- [ ] Pair a phone in Garmin Connect and use a synthetic fixture behind a trusted certificate. Verify a public DNS route, LAN DNS and private split DNS, and Tailscale. Repeat on Android and iOS before claiming both.
- [ ] Capture the *presence* of a synthetic Authorization header, never its value, for same-origin hops, different host/port, HTTPS to HTTP, and chained redirects. Confirm behavior with both phone and native transports if present.
- [ ] Check groups, duplicate usernames, favourites, leading zeroes, eight digits, a nonstandard period, and HOTP suppression. Compare a selected code to the fixture response. For a real instance, defer testing with a PAT until transport verification.
- [ ] Unpair phone or take the server offline while a code is active. Check expiry hiding, back/lock cleanup, stale callbacks, auto refresh, and Glance privacy.
- [ ] Check renderer behavior when the screen dims, on return from an interruption, and for a `large` account list.
