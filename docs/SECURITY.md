# Security and threat model

## Trust boundary

2FAuth for Garmin accepts HTTPS installation URLs and constructs its own read-only paths. It sends the bearer credential only in an authorization header. Garmin Connect brokers the HTTP connection using its own transport. The app cannot observe the final URL, control redirect handling, pin a certificate, or guarantee that the relay strips Authorization on cross-origin redirects. The preview therefore accepts only the public synthetic fixture token. No private token is needed to test. [Garmin Communications API](https://developer.garmin.com/connect-iq/api-docs/Toybox/Communications.html)

| Threat | App behavior and residual risk |
| --- | --- |
| Lost or stolen watch | Manual and inactivity privacy locking hide the code and release transient state. Persistent settings can reopen the app without verification. The lock is a display privacy control. |
| Token extraction | Garmin application properties can hold settings. The current docs do not establish hardware-backed confidentiality through watch, phone, PC, backups and SET files. A masked setting is a UI treatment. A session-only fixture setup avoids persistence but still requires testing native input limits for long PATs. |
| Malicious network or proxy | Use direct HTTPS with a valid trusted certificate and correct DNS. A compromised phone, trusted CA or allowed origin can still intercept data. Live credentials remain gated because redirect control is absent. |
| Compromised 2FAuth instance | The instance controls accounts, times and displayed codes. Response shape and type checks reduce display and storage exposure. The app cannot validate the authenticity of the underlying account or code independent of the server. |
| Unauthorized settings access | Someone with access to Garmin settings or a copied SET file may see, replace or redirect configured credentials. Delete local credentials from the watch menu, clear the settings client entry when appropriate, and revoke an exposed PAT at the source. Local deletion is not forensic erasure. |
| Expired or stale code | Countdown uses the documented step boundary and conservative monotonic bounds. The paint path rechecks expiry and never displays a value when remaining time is zero. Codes are fetched in the foreground for one selection and cleared on back, lock and exit. |
| Unexpected sensitive fields | Only approved metadata and the selected code are read into app objects. Garmin's JSON decoder may temporarily hold the complete HTTP response even when the app ignores unexpected fields. A malicious server could put sensitive text into otherwise allowed fields. |
| Diagnostics and platform storage | The app makes no account, OTP or token logging calls. The operating system, Garmin tools, the relay and the server have independent diagnostic behavior. Keep debugger HTTP captures, app settings and test screenshots synthetic. |

## Credentials and permissions

2FAuth PATs authenticate as their owner. The official public documentation does not describe a read-only scope limited to the listed endpoints. Application-level read-only paths do not change token privilege. Upstream account sharing can grant another registered 2FAuth user the ability to generate codes without viewing the underlying secrets of the shared accounts. After deployment verification, a dedicated user with only the required shares is preferable to an owner's credential. [PAT documentation](https://docs.2fauth.app/security/authentication/pat/) · [Account sharing](https://docs.2fauth.app/usage/2fa-sharing/)

The app has no PIN in this preview. The SDK exposes general cryptographic primitives, but this project has no verified hardware-bound secret or durable platform throttling boundary for a low-entropy PIN. A local PIN with an extractable verifier would provide weaker protection than the UI could imply. No custom cryptography is used. The app persists no OTP code and provides no offline account metadata cache.
