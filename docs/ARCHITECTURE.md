# Architecture

```mermaid
flowchart LR
    View[Account list and OTP view] --> Session[Foreground TOTP session]
    View --> Preferences[App settings and local account IDs]
    Session --> Client[Allowlisted HTTPS GET requests]
    Client --> Relay[Garmin Connect phone relay]
    Relay --> Server[User-configured 2FAuth]
```

`TwoFAuthApp.mc` owns the foreground lifecycle, immutable display strings, navigation, setup and settings. `TwoFAuthClient.mc` builds the fixed API routes and captures each request ID and start time. `Config.mc` validates the base URL and keeps local preferences scoped by normalized installation URL. `OtpSession.mc` owns the transient selected code, retry state and countdown. `Theme.mc` renders platform fonts and proportional round-screen geometry.

Configuration is one active instance. Keeping several PATs in properties would expand exposure and require explicit per-account scoping and settings UX. The current application persists favourites and the last selected ID only for the configured URL. Temporary sessions keep the supplied fixture credential and favourites in memory. A large list has a 250-account application cap after Garmin parses it, and there is no API pagination for the collection. Garmin transport can reject an oversized response before that cap applies.

Switching accounts or screens logically invalidates the callback and cancels pending communications. Only one request is outstanding in the app at a time. The settings callback reloads configuration and invalidates the code. Lock and shutdown clear account metadata and session references. A lightweight Glance checks phone connection state and avoids network requests.
