# Eye Guardian

[![Android checks](https://github.com/JensonCode007/Eye-Guardian/actions/workflows/android.yml/badge.svg?branch=main)](https://github.com/JensonCode007/Eye-Guardian/actions/workflows/android.yml)
[![0.1.8 build metrics — 27 tests passed, approximately 49.7 MB release APK](docs/build-metrics.svg)](METRICS.md)

Your phone drifts closer as you read. Eye Guardian learns the distance you choose and gives you a gentle reminder when you stay too close. It also helps you take breaks and spot patterns in your screen time.

**Android 8+ · Offline · No account · Camera frames stay on your phone**

## Get started

1. [Download the signed APK](https://github.com/JensonCode007/Eye-Guardian/releases/latest/download/eye-guardian-test.apk) and open it on your phone.
2. Open **Distance Lab → Set custom distance**. Hold your phone comfortably, tap **Set this distance**, then save your mode.
3. Turn on **Background protection** if you want reminders in other apps. Camera and notification access are optional for other features.

## Build and contribute

Open `Android/` in Android Studio with SDK 37 installed. From that folder, run `./gradlew testDebugUnitTest lintDebug assembleInstallable` or use `.\gradlew.bat` on Windows. See the [contribution guidelines](CONTRIBUTING.md).

[Features & help](HELP.md) · [Build sizes & metrics](METRICS.md) · [Privacy](PRIVACY.md) · [Security](SECURITY.md) · [Changelog](CHANGELOG.md) · [MIT license](LICENSE)
