# Eye Guardian for iPhone

Native SwiftUI test build for iOS 17 or later. The Android release stays on main. The iPhone build uses Apple Vision, AVFoundation and local notifications. No Mac is required to download or sign this test build on Windows.

## Windows → iPhone

1. Sign in to GitHub. Open [iPhone builds](https://github.com/JensonCode007/Eye-Guardian/actions/workflows/iphone.yml?query=branch%3Afeature-branch). Choose the latest successful feature-branch run. Download **Eye-Guardian-iPhone** from Artifacts and extract the ZIP. The earlier 4047f9a run contains a UI prototype only.
2. Compare `Get-FileHash .\EyeGuardian-unsigned.ipa -Algorithm SHA256` in PowerShell with SHA256SUMS.txt. The IPA needs signing before installation.
3. If you trust the third-party signer, install [Sideloadly for Windows](https://sideloadly.io/) and follow its current Windows prerequisites for iTunes and iCloud. Review the signer's account and authentication practices before continuing.
4. Connect your unlocked iPhone by USB, accept Trust This Computer on your own PC, select the phone in Sideloadly, drag in the extracted IPA and use your own Apple Account. Enter credentials and verification codes only in the signing flow. Never share them in chats, commits or GitHub secrets.
5. Select Start. If prompted on the phone, trust your own developer profile in Settings → General → VPN & Device Management. Enable Developer Mode in Settings → Privacy & Security if required, restart and confirm. Only trust builds you have reviewed. Developer Mode lowers device protections.
6. Free signing typically lasts seven days. Refresh before expiry using the same account and app identifier. Keep the app installed to preserve data. A signed IPA cannot be installed by simply tapping a GitHub download.

## Test checklist

- Open Distance Lab, tap Start front camera and grant access. In good light, hold still alone, tap Set this distance, name the profile and save it. Check the preview orientation, step closer and wait for the delay.
- Compare Public and Private with a second person who agrees to participate. Face selection is approximate. A photo may also trigger an alert.
- In Settings, enable blink reminders at 15 seconds and head tilt. Reopen Distance Lab. Check the timer and angle estimates. Blink estimates use eye shape and can miss blinks. Optimization mode slows sampling without a visible face.
- Leave the app and verify capture stops. Start a break, grant local notifications and check the reminder after 20 minutes. Confirm early stops earn no XP and late returns earn one block unless extended. Scheduled resets run even during screen-off time.
- Check Focus Trail, outdoor logging and Insights. Confirm exported reports contain only the selected local information before sharing.

## Privacy and scope

Camera analysis is foreground-only. iOS [restricts background camera capture](https://developer.apple.com/documentation/avfoundation/avcapturesession/interruptionreason/videodevicenotavailableinbackground). Local reminders are time-based. The prototype does not access other apps' usage, which requires [Screen Time capabilities](https://developer.apple.com/documentation/familycontrols/requesting-the-family-controls-entitlement). It does not implement Android's per-app coaching, adaptive blink-rate alerts or custom notification sounds.

Frames and facial landmarks are processed in memory. The app saves relative calibration values, preferences and daily activity totals locally. The journal uses protected atomic writes and requests backup exclusion. iOS may back up preferences. Clear history in Settings. Reports you share are controlled by the destination. The app has no account, networking or remote crash reporting. GitHub and the third-party signer are separate services. This is an experimental wellness tool.

## Build

[Workflow](../.github/workflows/iphone.yml) runs Swift checks, builds device and simulator apps, packages an unsigned IPA and smoke-tests simulator launch. Hardware and physical camera behavior require an iPhone. The build script uses the existing launcher image from Android. Apple signing credentials are never used by the workflow.
