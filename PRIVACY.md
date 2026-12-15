# Privacy policy

2FAuth for Garmin is an unofficial open-source Connect IQ client. It uses the address and personal access token supplied by the user to synchronize account metadata and underlying TOTP seeds from the user's 2FAuth instance through Garmin's Connect IQ communication infrastructure. Garmin operates its relay and apps under its separate policies. The maintainers do not receive the stored data.

The watch stores the configured URL and token in Garmin application properties and stores a seed snapshot in application storage. The snapshot contains eligible seeds, account and group metadata, a credential fingerprint, and the time of the last successful sync. Local preferences can store favourites and the last selection. Codes are generated on-device and are not persisted. There is no analytics, advertising, or maintainer service.

Use **Remove account seeds** in the watch app to clear its snapshot, local settings and selection preferences. Revoking a PAT at 2FAuth stops subsequent syncs. Replacing a seed at the original service is necessary to invalidate a copy of that seed. The app does not guarantee deletion from Garmin settings clients or backups. Keep credentials, seeds and live codes out of support requests. The eventual Store listing must provide a public support contact and policy URL.
