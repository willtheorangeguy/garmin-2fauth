# Release and Connect IQ Store readiness

The current PRG and IQ are developer preview artifacts signed with a local development key. The build result can be sideloaded for controlled tests. Before public Store submission, validate the offline preview's settings workflow and daily sync on a physical watch, and include the security disclosure in the listing.

1. Verify both first sync and offline code generation on a physical watch using synthetic seeds. Retain the iPhone redirect finding in the listing while the affected transport remains in use.
2. Exercise the physical checklist, settings sync, inactivity controls and all queued communication scenarios. Choose a minimum supported firmware from actual results.
3. Establish a public privacy policy URL and support contact. Review the provisional title for descriptive trademark use and retain the original shield artwork. The project uses platform fonts and no Garmin or 2FAuth logo assets. Review Garmin's current terms. [Review guidelines](https://developer.garmin.com/connect-iq/articles/app-review-guidelines/Overview.html) · [Brand guidelines](https://developer.garmin.com/brand-guidelines/connect-iq/)
4. Sign an authorized release build with the production DER key and retain it securely for future updates. Run `python scripts/ciq.py package --key PATH_TO_PRODUCTION_KEY.der`, then verify the manifest and supported targets.
5. Use an authorized Connect IQ beta for phone settings tests, followed by the standard Store review process. [Garmin submission workflow](https://developer.garmin.com/connect-iq/submit-an-app/)

## CI

CI runs fixture tests and validates Compose on the hosted runner. Set the repository variable `CONNECTIQ_RUNNER_ENABLED` to `true` once the runner is available. Tag builds and manually requested SDK builds require an explicitly provisioned and trusted self-hosted Linux runner with labels `self-hosted` and `garmin-ciq`, the official installed SDK and device profile, Java, OpenSSL and a running simulator. The SDK is not mirrored or downloaded by CI. Accept Garmin's current license through the official installation mechanism. [SDK agreement](https://developer.garmin.com/downloads/connect-iq/sdks/agreement.html)

The workflow generates an ephemeral developer signing key, produces a PRG and packages the IQ on version tags. These are GitHub Actions artifacts. For a separately authorized production signing workflow, use a protected GitHub environment and store a base64-encoded DER in an environment secret such as `CONNECTIQ_RELEASE_KEY_B64`. Decode into the runner temp directory, pass its path as `CONNECTIQ_KEY`, and remove it in an always-run cleanup step. Keep publishing permissions out of the build workflow.

## Draft Store description

2FAuth for Garmin syncs account seeds from your own HTTPS 2FAuth server through Garmin Connect and generates time-based codes on the watch, even when the phone is offline. It attempts daily sync when available. Browse accounts and groups, mark favourites, and view codes with a countdown. This is an unofficial community client independent of Garmin and the 2FAuth maintainers.

**Security disclosure.** Sync stores copies of your TOTP seeds on the watch. Anyone who extracts a seed can generate future codes until you replace that seed at the original service. On a tested iPhone, Garmin Connect forwarded the 2FAuth access token to a different HTTPS host on redirect. Connect IQ gives this app no documented redirect control. Use a canonical HTTPS URL for an instance you control, and install the app only if you accept these risks.
