# Security and threat model

## Trust boundary

The offline design synchronizes underlying TOTP seeds from the configured HTTPS 2FAuth instance through Garmin Connect. After a successful sync the watch can generate codes while offline. Every sync sends the PAT in an Authorization header. A physical Forerunner 170 paired with an iPhone forwarded the synthetic header to a different HTTPS hostname on all five redirect codes tested. Garmin's API has no documented way to block the redirect or observe its destination. An unauthenticated preflight cannot guarantee the behavior of a later authenticated request. [Feasibility results](FEASIBILITY.md) · [Garmin Communications API](https://developer.garmin.com/connect-iq/api-docs/Toybox/Communications.html)

Install and configure the app only if you accept this risk and the consequences of storing seeds on the watch. Use a canonical HTTPS URL for an instance you trust. HTTPS protects data in transit to a recipient, including a redirect recipient if the relay sends the header there.

| Threat | App behavior and residual risk |
| --- | --- |
| Lost or stolen watch | The inactivity lock clears transient code and account objects. Persistent settings can reopen the app without verification. Someone who extracts a saved seed can generate future codes. Replace each affected seed at its original service and revoke the PAT. |
| Token or seed extraction | The app stores seeds in Garmin application storage and reads the PAT from application properties. No hardware-backed or application-level encryption is claimed. Background sync needs access to both the configured credential and storage. |
| Compromised network, phone or proxy | HTTPS relies on the relay's certificate validation and trust configuration. Cross-host Authorization forwarding was observed on iPhone. |
| Compromised 2FAuth instance | The instance supplies seeds and account metadata. The app validates expected fields and formats. It cannot independently verify that a seed came from the service identified by a label. |
| Unauthorized settings access | A person who can edit the installation URL or PAT can redirect future configured syncs. The saved snapshot is scoped to the URL and a digest of the PAT. Removing credentials clears the snapshot through the watch menu. |
| Expired code or wrong clock | Local generation and validity use the watch clock. A poorly synchronized clock can produce the wrong code. Rendering checks the current interval before displaying the value. |
| Unexpected response | Raw API data is transient. Only bounded fields and supported TOTP seeds are persisted. A failed refresh does not overwrite the last successful snapshot. |
| Logging and diagnostics | The app does not log credentials, seeds or codes. Garmin's transport, the server, and debugging tools can have their own diagnostic behavior. Use synthetic accounts for testing. |

A compromised PAT can exercise its actual server permissions regardless of the app's read-only API routes. Revoking it ends future syncs but cannot revoke a copied seed. A 2FAuth account shared without permission to read its seed is unavailable offline. [2FAuth token documentation](https://docs.2fauth.app/security/authentication/pat/) · [2FAuth sharing](https://docs.2fauth.app/usage/2fa-sharing/)

No PIN, hardware-backed vault, or forensic erase is provided. The privacy lock protects what is visible on the screen.
