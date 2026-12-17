# Troubleshooting

| Problem | Check |
| --- | --- |
| Garmin error `-300` or timeout | Open Garmin Connect on the paired phone, check the same HTTPS address from the phone, and grant Local Network access on iPhone for LAN servers. |
| HTTP 401 or 403 during sync | Verify the PAT and its expiry. A request without a PAT can legitimately return 401. |
| Sync returns an unsupported response | Check that `/api/v1` is served by 2FAuth and that any proxy does not send an SSO login page. |
| Code is unavailable | Check the OTP type and algorithm, and whether the token owner can access the account's seed. |
| A code is rejected | Verify the watch clock is accurate and the account seed is current. |
| A large snapshot fails | Up to 100 records are supported in this preview. Garmin request, background memory and storage limits can be lower. |
