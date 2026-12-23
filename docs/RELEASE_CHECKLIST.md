# Release readiness checklist

Copy this into the release pull request and tick it there. It starts empty for
every release.

## A. Code and tests (automatable)

- [ ] `dart format --output=none --set-exit-if-changed .`
- [ ] `flutter analyze` has no issues
- [ ] `flutter test` is green
- [ ] `cd webapp && npx tsc --noEmit && npx eslint src && npm test && npx next build`
- [ ] `npx playwright test` (desktop + mobile projects)
- [ ] `npm audit --omit=dev` reports no high or critical issues
- [ ] On-device integration tests pass on an emulator:
      `flutter test integration_test -d <android-device>`
- [ ] Integration tests pass on at least one **physical arm64** phone (they remove the
      installed app and its data, so use a spare phone)

## B. Version and documents

- [ ] `pubspec.yaml` version bumped (patch to 100, then minor)
- [ ] `CHANGELOG.md`, `RELEASE_NOTES.md`, README badge agree
      (`test/regressions/release_truth_test.dart` enforces this)
- [ ] `docs/KNOWN_LIMITATIONS.md` updated for anything new or removed
- [ ] If `bridge/` changed: `bridgeVersion`, `setup.sh` and
      `latestBridgeVersion` agree, and the release carries the Linux binaries
      plus `windows-amd64`, `darwin-arm64` and `darwin-amd64` for
      `share-models` ([guide](PAIRED_COMPUTER.md))
- [ ] Release notes state signing status and ABI coverage honestly
- [ ] Screenshots in README and release match the shipped UI

## C. Signing and artifacts

- [ ] APKs built with `-Prelease.requireSigning=true`
- [ ] `verify-apk-signature.mjs` passes, and the certificate is the one in
      [RELEASE_SIGNING.md](RELEASE_SIGNING.md)
- [ ] `SHA256SUMS.txt` generated from the exact uploaded files
- [ ] Fresh install works, and an update from the last release keeps chats,
      settings, documents and models

## D. Privacy and policy

- [ ] `assets/network_policy.json` still lists every outbound destination
- [ ] No new `http.Client`, `Dio` or `launchUrl` outside the gateway
      (regression tests enforce this)
- [ ] Strict Offline smoke test: model search, download, update check and web
      search are all blocked with a reason
- [ ] Web edition: Playwright "no third-party requests" test is green

## E. Smoke test on a phone

- [ ] Every step in [RELEASE_SMOKE_TEST.md](RELEASE_SMOKE_TEST.md) passes on the
      signed APK, and the result is recorded there

## F. Publication (maintainer only)

- [ ] GitHub release created from the signed build and marked **latest**
- [ ] The same version on both Google Play testing tracks
- [ ] Repository description, topics and social preview updated
- [ ] Announcement copy checked: no absolute offline claims, no speed that was
      not measured
