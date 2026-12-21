# Eye Guardian measurements · v0.1.8

[Current GitHub release](https://github.com/JensonCode007/Eye-Guardian/releases/latest) · [Android checks and test artifacts](https://github.com/JensonCode007/Eye-Guardian/actions/workflows/android.yml)

## Download sizes

One APK is enough. Use the first row for normal installation. MB below means one million bytes. Installed storage will differ.

| Build | Local APK bytes | MB | Distribution |
| --- | ---: | ---: | --- |
| Release | 49,708,937 | 49.71 | Signed APK on GitHub Releases |
| Installable debug | 54,598,306 | 54.60 | Eye Guardian Test in Actions artifacts |
| Standard debug | 55,025,432 | 55.03 | Local Android Studio development |

The release measurement used a local test key. Check the signed asset on GitHub for its exact size. The release archive contains 33.45 MB of native libraries across CPU architectures, 11.11 MB of compiled app and dependency code, and 3.85 MB of assets. Shrinking is disabled pending further startup testing.

## Repository activity

Before v0.1.8, GitHub reported **10 APK downloads** across five releases. These count asset downloads, including repeat downloads. They cannot establish installs or active users.

| Tag | v0.1.3 | v0.1.4 | v0.1.5 | v0.1.6 | v0.1.7 |
| --- | ---: | ---: | ---: | ---: | ---: |
| APK downloads | 2 | 2 | 3 | 2 | 1 |

[Live release asset data](https://api.github.com/repos/JensonCode007/Eye-Guardian/releases) includes each file's size and download count. Count only names ending in `.apk` to exclude checksum downloads.

## Verification and performance

All 27 local JVM tests passed. Debug lint and release assembly passed. The local release manifest contained no INTERNET permission. The README build badge is a snapshot of this version. Refresh it alongside these measurements for each release.

In an earlier development build on an A142, a short foreground sample reached 135–141% CPU on Android's per-core scale. Several idle samples read 0%. These are snapshots from before the beta switch. They do not demonstrate savings or sustained load.

For a comparison, run each mode for the same duration on one device with fixed lighting, brightness, profiles and blink settings. Alternate the order, repeat each run, and separate face-visible, empty-frame and locked-screen periods. Record CPU, unplugged battery change, missed alerts and unlock recovery. Checks per second in Distance Lab measure sampling frequency only. Battery savings remain unverified.
