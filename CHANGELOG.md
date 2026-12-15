# Changelog

## 0.2.0 offline preview

- Sync TOTP account seeds from 2FAuth and generate SHA-1 and SHA-256 codes offline.
- Schedule a daily background sync and retain the last successful snapshot during network failures.
- Document the tested iPhone bearer-token redirect behavior and the risks of keeping seeds on the watch.

## 0.1.0 developer preview

- Forerunner 170 account, group and code views with round-screen navigation.
- Direct synthetic HTTPS integration, conservative expiry, and automatic refresh.
- Favourites, sort options, inactivity privacy lock, and a code-free Glance.
- Development fixture, SDK test harness, CI configuration and signed preview packaging.
- The relay redirect acceptance gate keeps live bearer credentials disabled.
