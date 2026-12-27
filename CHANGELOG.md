# Changelog

## 0.8.8 (2026-12-27)

- Adaptive 429 backoff in live probing: on a rate limit the app waits
  longer each time (6s, 12s, 24s, capped at 60s), retries the same model
  up to 3 times, and doubles the gap between that provider model tests
  (capped at 30s) before giving up on the provider.
- Sync settings trim the server URL and passphrase, force LTR with no
  autocorrect/autocapitalize on both fields, and show the specific sync
  error in Persian (wrong passphrase vs network/timeout vs decrypt).

## 0.8.7 (2026-12-27)

- Secure automatic provider/key sync with OpenChamber via the user's own
  server: encrypted payload (AES-256-GCM + PBKDF2), passphrase set by the
  user, auto-sync on launch plus a manual settings card, newest-wins
  merge, deletions never applied automatically.
- Catalog cleanup continued: Mistral removed and card-only Cerebras trial
  excluded; 22 providers / 299 models.

## 0.8.6 (2026-12-27)

- Catalog cleanup: Perch AI, Chutes.ai and Grok (xAI) removed (no usable
  free API access); 23 providers / 309 models, with a permanent exclusion
  filter so upstream refreshes cannot re-add them.
- Live probing paces models of one provider (0.7s gap), retries once after
  a 429 with a 6s wait, and cuts the per-model timeout from 12s to 8s so
  slow models stop holding the free-tier quota.

## 0.8.5 (2026-12-27)

- «بهترین مدل الان» card on the home screen: one recommended model ranked
  by Persian quality (when evaluated), 7-day stability and latency, with a
  copy-config button (key stays a placeholder) and a quality-eval button.
- Persian quality eval in the app: the 12-test set from the server eval
  script, deterministic local checks plus an LLM judge from a different
  provider (never the model under test). Without a judge only local
  checks score and the result says so.
- Live-test history is now stored per provider/model (bounded: 30 days,
  newest 6000 rows). Model tiles show 7-day stability and average
  latency; models that used to answer and now fail surface in a
  «مدل‌هایی که دیگر جواب نمی‌دهند» notice on the home screen.
- Probe stop message names the real reason: rate limit vs unreachable
  provider, instead of always blaming a 429.
- Release workflow no longer uploads debug-signed CI APKs to GitHub
  releases (they could overwrite the signed assets); it is manual-only
  and produces workflow artifacts. Signed releases are uploaded by hand.

## 0.8.4 (2026-12-26)

- Single-provider live test: from the Keys tab, «تست این پرووایدر» on a
  provider card probes only that provider with its saved key and streams
  per-model results with a live X-of-Y summary and a stop button. Custom
  providers are supported; results replace only that provider's rows.
- Catalog updated to 26 providers / 316 models (2026-12-26): Requesty,
  SambaNova Cloud and Vercel AI Gateway added with their free quotas.

## 0.8.3 (2026-12-25)

- Live model probing is much faster: up to 6 providers are probed in
  parallel (models inside a provider stay serial so rate limits and the
  stop-on-429 behaviour are unchanged), each provider's best-ranked models
  are probed first, and an unreachable provider is skipped after 3
  consecutive timeouts instead of timing out on every model.
- Shorter timeouts: probe 20s -> 12s, model discovery 20s -> 10s, plus a
  separate 6s connect timeout.
- Results now appear provider by provider as they finish instead of only
  at the end of the whole run.
- Home screen redesigned (ui-ux-pro-max direction): clearer dashboard
  hierarchy and model tiles, keeping the Persian RTL layout.

## 0.8.2 (2026-12-25)

- Catalog refresh now tries the freellm-finder catalog API on Altare
  (`https://freellm-api.go.altare.global/catalog`) first, with ETag/304
  caching so an unchanged catalog costs almost nothing. Freshness still
  comes from the catalog's own `sourceUpdatedAt`, and a suspiciously small
  payload is rejected so a bad response cannot replace a good catalog.
- If the API is unreachable the app falls back exactly as before: live
  upstream sources, then the bundled catalog asset marked stale.

## 0.8.1 (2026-12-25)

- Stable release signing: release builds are now signed with a fixed release
  key (`android/key.properties`, not committed) instead of a fresh debug key
  per build. Builds without `key.properties` (CI, other machines) still fall
  back to the debug key.
- Because the signature changed, 0.8.1 cannot be installed over 0.8.0 or
  earlier: export the encrypted backup, uninstall the old version once,
  install 0.8.1, restore the backup. From 0.8.1 on, updates install directly
  over the previous version.

## 0.8.0 (2026-12-25)

- Fixed catalog data sources (dead `freellm.net/status.json`, moved
  `models.json`) and honest catalog freshness from the source's own date;
  bundled data refreshed to 23 providers / 306 models (2026-12-24).
- Encrypted full backup file with every key (AES-256-GCM, PBKDF2 passphrase)
  and restore from file.
- OpenCode/OpenChamber `opencode.json` export from saved keys with fallback
  order; env-var key references by default, real keys only on explicit opt-in.
- Per-key health on the keys screen: last successful probe, requests today.
- Android: cleartext http scoped to local endpoints via network security
  config; Android cloud backup / device transfer disabled so keys cannot
  leave through them.
- Toolchain: AGP 8.9.1, Kotlin 2.1.0, Gradle 8.12, Java 17; dependency
  overrides removed.
- Weekly GitHub Actions data-refresh workflow opening a pull request.
- RTL / dark / large-font layout guard tests.

## 0.7.0

- See `docs/RELEASE-NOTES.md`.
