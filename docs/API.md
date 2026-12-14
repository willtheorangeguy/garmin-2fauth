# 2FAuth API contract

The [2FAuth OpenAPI latest YAML](https://github.com/Bubka/2FAuth-API/blob/main/2fauth-api-latest.yaml) identified itself as 1.10.0 during implementation. The [current 2FAuth resource implementation](https://github.com/Bubka/2FAuth/blob/master/app/Api/v1/Resources/TwoFAccountReadResource.php) resolves details relevant to safe selected-code generation.

| GET path under the configured installation | Documented shape | Client usage |
| --- | --- | --- |
| `/api/v1/twofaccounts?withSecret=0` | Top-level array of account objects | Initial list and manual reload. Omits `withOtp` entirely. |
| `/api/v1/twofaccounts/{id}?withSecret=0&withOtp=1` | Account object with nested `otp` for time-based accounts | Retrieves the selected account with a server-side HOTP guard. |
| `/api/v1/groups` | Top-level array of group objects | Loads group names on demand. |
| `/api/v1/groups/{id}/twofaccounts?withSecret=0` | Top-level account array | Verified in the spec and fixture. The watch filters its initial account list locally. |
| `/api/v1/twofaccounts/{id}/otp` | Standalone OTP object with `password`, type and TOTP timing | This route can advance HOTP counters. The watch uses the single-account expansion above. |

The app authenticates with `Authorization: Bearer …`. It retains only a positive account ID, group ID, bounded display labels, TOTP eligibility and supported digit count. Group rows retain only a positive ID and name. The selected response must match the account ID and type, and its password must be a six- or eight-character decimal string. Leading zeroes survive formatting. Based on the current resource source, `withSecret=0` is required because omitted secret suppression is not safe to assume across endpoints. The app discards `next_password`, icons, URI fields, secrets and other values.

The upstream TOTP model computes a password at `generated_at` using the period step. The next boundary is `generated_at - generated_at % period + period`. The app conservatively measures the available interval from the start of the request, subtracts one second for timestamp quantization, and also hides the code when the watch epoch has reached the server boundary. It rejects responses with clock skew or apparent staleness beyond the expected request duration plus a five-second allowance. This can hide codes early on slow connections. An automatic refresh uses at least two seconds between OTP requests and at most one retry for a boundary race. HTTP 429 applies a one-minute cooldown. [Upstream OTP computation](https://github.com/Bubka/2FAuth/blob/master/app/Models/TwoFAccount.php)

Steam is also time-based but currently unavailable because 2FAuth uses a separate five-character algorithm and the app intentionally accepts the ordinary TOTP contract only.
