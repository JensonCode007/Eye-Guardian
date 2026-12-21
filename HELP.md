# Eye Guardian help

[Install the latest GitHub test release](https://github.com/JensonCode007/Eye-Guardian/releases/latest) · [Privacy](PRIVACY.md) · [Data storage](DATA_INTEGRITY.md)

## Install or update

Download **eye-guardian-test.apk** and **SHA256SUMS.txt** from the same release. Compare the hash with `Get-FileHash .\eye-guardian-test.apk -Algorithm SHA256` on Windows or `sha256sum -c SHA256SUMS.txt` on Linux. Open the APK on Android 8 or newer. If prompted, allow installs from that source and turn the permission off again when done.

For updates, install over the previous GitHub release. A signature conflict usually means the installed copy uses another signing key. Keep the existing app while you check its source. Uninstalling erases its private data. Developers can build a [separate test copy](CONTRIBUTING.md).

## Set your viewing distance

In **Distance Lab**, choose Reading, Study, Work or Gaming. For a personal mode, tap **Set custom distance**, name it, and open the camera with one face visible. Hold still until ready, tap **Set this distance**, choose the first alert delay and repeat interval, then save. Recalibrate if your posture or phone orientation changes.

The camera compares face size with your reference. A 7% increase shows “Getting close” and a 12% increase starts the warning timer. These percentages describe the image, not centimetres.

**Public** follows the likely viewer using face size, position and movement. **Private** also asks about a second face after two seconds. Choose **Yes** to ignore until the extra face has gone for three seconds, or **No** to check again in 30 seconds. Photos can trigger alerts. The app cannot tell who is watching your screen.

## Stay protected in other apps

Start **Background protection** from Distance Lab with camera and notification access. A persistent notification shows the camera state. Locking pauses checks. After unlocking, allow a few seconds for new readings. If the camera stays interrupted, close other camera apps and tap **Retry camera now**. Only run one copy of Eye Guardian at a time.

Check **Settings → Distance & background** for battery restrictions. After a reboot you may need to reopen the app. Check notification channels in **Sounds** if reminders are silent.

## Try Advanced

- **Blink reminders** default to two minutes of visible face time. Use 15 seconds to test. Adaptive mode uses two consecutive minutes with fewer than eight detected blinks each. Glasses, lighting and pose can affect detection.
- **Head angle** checks sustained tilt relative to the phone for ten seconds. **Screen brightness** compares the system setting with a dim camera scene.
- **Wind-down** uses app timing during your bedtime window. **Outdoor time** uses manual check-ins.
- **Optimization mode (Beta)** reduces checks when a face is missing or distance alone is steady. Compare checks per second in Distance Lab. See [measurement limits](METRICS.md).

## Breaks, reports and data

Usage Access enables app-time trends and long-session reminders. Set reset intervals in **Eye resets**. A manual break earns 20 XP after a full 20 minutes. Confirm continued breaks for additional completed blocks. Focus Trail includes challenges and unlockable balls.

Use **Activity report** to export a date range as PDF or JPEG. Reports can contain personal details. Delete exported copies separately. **Privacy & diagnostics** lets you clear history and local crash logs.

Eye Guardian offers everyday reminders. It cannot diagnose, treat or prevent eye conditions.
