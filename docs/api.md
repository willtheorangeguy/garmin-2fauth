# 2FAuth API contract

The [2FAuth OpenAPI latest YAML](https://github.com/Bubka/2FAuth-API/blob/main/2fauth-api-latest.yaml) documents account lists, groups, PAT authentication and the `withSecret` query parameter.

| Endpoint | Usage |
| --- | --- |
| `GET /api/v1/twofaccounts?withSecret=1` | Retrieves account metadata and secrets visible to the PAT owner for the offline snapshot. |
| `GET /api/v1/groups` | Resolves group names when at least one account belongs to a group. The app can show group IDs if this request fails. |

Requests use `Authorization: Bearer …` and HTTPS. The account parser retains only IDs, group membership, display labels and validated parameters for supported TOTP. Seeds outside the supported set are discarded. The bulk response may contain seed fields for other account types before filtering. Shared accounts whose secrets are withheld cannot generate an offline code. The app never invokes server OTP generation, migration, export, write or HOTP endpoints.

Local generation implements RFC 6238 with the watch's Unix time, the period and the digit count from 2FAuth. It uses Garmin's HMAC-SHA-256 and the RFC 2104 HMAC composition over Garmin's native SHA-1 hash. The Forerunner 170 simulator rejected SHA-1 through the SDK's HMAC constructor. Both algorithms are tested against RFC vectors. This preview supports six and eight digits with leading zeroes. SHA-512, HOTP and Steam are unavailable. [RFC 6238](https://www.rfc-editor.org/rfc/rfc6238) · [Garmin HMAC API](https://developer.garmin.com/connect-iq/api-docs/Toybox/Cryptography/HashBasedMessageAuthenticationCode.html)
