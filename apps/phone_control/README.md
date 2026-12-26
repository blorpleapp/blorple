# Phone Control

A companion app for Blorple that does tasks in the other apps on your phone. What it does and how to use it: [docs/PHONE_CONTROL.md](../../docs/PHONE_CONTROL.md).

It has no models of its own. `BlorpleLink` asks Blorple for access and then uses its models over `127.0.0.1`. Design and native code shared with Blorple are in `packages/blorple_shared`.

## Release

1. Raise `version` in `pubspec.yaml` (`1.0.1+2`).
2. `flutter build apk --release --android-project-arg=release.requireSigning=true`. It signs with Blorple's release key, see [docs/RELEASE_SIGNING.md](../../docs/RELEASE_SIGNING.md).
3. Rename the file to `blorple-phone-control-<version>.apk` and upload it to the `phone-control` release. Installed apps look for that name there. Delete the older APK afterwards.
