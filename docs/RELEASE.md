# Release and Connect IQ Store readiness

The current PRG and IQ are developer preview artifacts signed with a local development key. The build result can be sideloaded for controlled tests. Public Store publication remains blocked on the production credential gate and paired-watch validation.

1. Obtain a documented, enforceable cross-origin redirect policy for Garmin's relay or equivalent supported transport. Validate with synthetic credentials across supported mobile and firmware versions.
2. Exercise the physical checklist, settings sync, inactivity controls and all queued communication scenarios. Choose a minimum supported firmware from actual results.
3. Establish a public privacy policy URL and support contact. Review the provisional title for descriptive trademark use and retain the original shield artwork. The project uses platform fonts and no Garmin or 2FAuth logo assets. Review Garmin's current terms. [Review guidelines](https://developer.garmin.com/connect-iq/articles/app-review-guidelines/Overview.html) · [Brand guidelines](https://developer.garmin.com/brand-guidelines/connect-iq/)
4. Sign an authorized release build with the production DER key and retain it securely for future updates. Run `python scripts/ciq.py package --key PATH_TO_PRODUCTION_KEY.der`, then verify the manifest and supported targets.
5. Use an authorized Connect IQ beta for phone settings tests, followed by the standard Store review process. [Garmin submission workflow](https://developer.garmin.com/connect-iq/submit-an-app/)

## CI

CI runs fixture tests and validates Compose on the hosted runner. Tag builds and manually requested SDK builds require an explicitly provisioned and trusted self-hosted Linux runner with labels `self-hosted` and `garmin-ciq`, the official installed SDK and device profile, Java, OpenSSL and a running simulator. The SDK is not mirrored or downloaded by CI. Accept Garmin's current license through the official installation mechanism. [SDK agreement](https://developer.garmin.com/downloads/connect-iq/sdks/agreement.html)

The workflow generates an ephemeral developer signing key, produces a PRG and packages the IQ on version tags. These are GitHub Actions artifacts. For a separately authorized production signing workflow, use a protected GitHub environment and store a base64-encoded DER in an environment secret such as `CONNECTIQ_RELEASE_KEY_B64`. Decode into the runner temp directory, pass its path as `CONNECTIQ_KEY`, and remove it in an always-run cleanup step. Keep publishing permissions out of the build workflow.

## Draft Store description

2FAuth for Garmin provides quick access to time-based two-factor codes from your own 2FAuth server. Browse accounts and groups, mark favourites, and view a selected code with a countdown. Uses the Garmin Connect phone connection and an HTTPS 2FAuth instance. This is an unofficial community client independent of Garmin and the 2FAuth maintainers.
