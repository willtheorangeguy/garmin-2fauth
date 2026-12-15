# Architecture

```mermaid
flowchart LR
    Server[Self-hosted 2FAuth] --> Relay[Garmin Connect over HTTPS]
    Relay --> Sync[Account and seed sync]
    Sync --> Cache[Scoped snapshot on watch]
    Cache --> Code[On-watch TOTP generation]
    Code --> View[Foreground code and countdown]
```

`Vault.mc` authorizes read-only sync requests, validates responses and replaces the stored snapshot only after a complete account response. The snapshot includes account IDs, group IDs, bounded display labels, supported TOTP seeds and a successful-sync timestamp. Its scope is the normalized installation URL and the SHA-256 fingerprint of the configured token. A failed refresh leaves the last successful snapshot usable. Removing configuration also removes the snapshot.

Opening the app triggers a first sync when needed and uses the cache immediately after setup. A scheduled Connect IQ background event attempts to sync about once a day while the watch app is closed. It exits if the snapshot is recent or configuration is missing. The foreground settings menu can refresh on demand. Phone connectivity and background scheduling determine when the attempt can succeed.

`OtpSession.mc` reads a selected stored seed and generates its code using the watch clock. Only the active code is held in memory. The app hides expired values and recalculates automatically if enabled. Groups, favourites and the Glance require no connection after sync. The Glance shows no code.

Connect IQ storage limits each value to 32 KB. This preview rejects account responses above 100 records or responses that cannot fit in a single stored snapshot. Background memory may impose a lower practical limit. Readable account metadata and seeds are readable by the app. The project makes no claim of hardware-backed storage.
