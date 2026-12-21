# Contributing

Open the Android directory in Android Studio with SDK 37 and use the checked-in Gradle wrapper. From that directory run

```sh
./gradlew testDebugUnitTest lintDebug assembleInstallable
```

In PowerShell use `.\gradlew.bat` instead of `./gradlew`. The output is `app/build/outputs/apk/installable/app-installable.apk`. Its package ends in `.test`, so it can coexist with the signed GitHub release. Use the same local debug key for subsequent updates. Different GitHub runners can generate incompatible debug keys.

## Before opening a pull request

1. Keep the change focused and add regression tests. Run the checks above.
2. For camera changes, test on a physical device with permissions denied and granted. Check screen lock, recovery, and one and multiple faces. Compare both optimization modes.
3. Keep frame processing on-device. Exclude private reports, faces, logs, local paths, APKs, credentials and signing files.
4. Describe what changed, how you verified it and any remaining limits. Follow [Security](SECURITY.md) for sensitive issues.

## Maintainers

Update both version fields and the [changelog](CHANGELOG.md). Follow the [release checklist](RELEASE_CHECKLIST.md). After main passes, push an annotated tag matching the version name, such as `v0.1.8`. The tag workflow verifies and signs the public APK using the four Android repository secrets already referenced in [release.yml](.github/workflows/release.yml). Preserve the signing key across updates. Verify the release assets and checksum. [Google Play preparation](PLAY_STORE_GUIDE.md) is separate.
