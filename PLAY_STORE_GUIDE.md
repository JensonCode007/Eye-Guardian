# Eye Guardian | First Google Play release

The local 0.1.8 candidate uses version code 8 and package com.eyeguardian.app. Check the highest version code already uploaded to Play before building. Each subsequent upload needs a higher code.

## 1. Register and verify

Open [Play Console](https://play.google.com/console/signup). Choose Personal if publishing as yourself, or Organization if publishing as a legal organization. Follow the identity, contact and device verification prompts. Review the details Google will display publicly before paying the [one-time US$25 fee](https://support.google.com/googleplay/android-developer/answer/6112435).

## 2. Test locally

Install Eye Guardian Test from the installable build. Its separate package ends in .test and starts with empty storage. Stop protection in the other copy first because both use the front camera. Test while stationary.

- Confirm Advanced starts off. Deny permissions first, then grant camera, notifications and Usage Access separately.
- Test normal blinking, briefly leaving the frame, glasses, low light, phone rotation, and a sustained head angle. Compare the estimated count with a manually counted minute. Avoid deliberately holding your eyes open.
- Check brightness advice with automatic brightness both on and off. Camera exposure and the system setting are approximate.
- Set bedtime to the current minute. Compare 40 minutes idle with 40 minutes of actual user-app activity. Check midnight and wake time.
- Log outdoor time twice, restart, check one 10 XP award and streak credit, then clear test data. Confirm all advanced settings and check-ins reset.
- Test battery use, camera handoff during calibration, phone calls, screen lock, reboot, notification controls and offline operation on the release build too.

## 3. Prepare the listing and privacy disclosures

In [All apps → Create app](https://support.google.com/googleplay/android-developer/answer/9859152), choose Eye Guardian, your default language, App, and Free if intended. Enter a support email. Use Health & Fitness if appropriate. Add a short and full description, a 512 × 512 icon, a 1024 × 500 feature graphic and at least two clean phone screenshots with sample data.

Add a dedicated private contact in PRIVACY.md, identify the publisher, date the policy and publish a public HTML copy, for example on GitHub Pages. Link it inside Settings and in Play Console. Explain camera use in other apps before activation and offer a clear way to decline and stop. Review [User Data](https://support.google.com/googleplay/android-developer/answer/10144311) and [ML Kit disclosures](https://developers.google.com/ml-kit/android-data-disclosure). Inspect the signed release manifest and network behavior. Verify SDK diagnostics before making any no-collection claim.

Complete App content including privacy, ads, app access, rating, target audience, [Data safety](https://support.google.com/googleplay/android-developer/answer/10787469), [Health apps](https://support.google.com/googleplay/android-developer/answer/14738291) and [camera foreground service](https://support.google.com/googleplay/android-developer/answer/13392821). Record a demo of starting protection, switching apps, the persistent notification, an alert and stopping. Explain why monitoring requires the camera and what stops working if interrupted. Review the direct battery exemption permission and remove it if unnecessary. Avoid claims about diagnosing strain, preventing disease or measuring blue light. Include a clear wellness disclaimer.

## 4. Sign the production bundle

Back up the original GitHub release keystore and passwords securely offline. Compare the certificate SHA-256 fingerprint of the installed GitHub release with the signing key you plan to use. The APK file checksum is different from the certificate fingerprint.

In Android Studio open Android, then Build → Generate Signed Bundle / APK → Android App Bundle → app. Choose the existing keystore, enter the alias and passwords locally, select release, and finish. Use the generated .aab for Play. Never upload the private keystore to the repository or share passwords in chat.

During the first release choose [Play App Signing](https://developer.android.com/studio/publish/app-signing). To support in-place upgrades from GitHub, choose the option to supply your existing app signing key and follow Google's encrypted key export instructions. Confirm the Play app signing certificate matches GitHub. A separate upload key can then sign future submissions. A different app signing certificate can prevent updates and force users to uninstall and lose local history.

## 5. Test through Google Play

Go to Testing → Internal testing. Add tester emails, create a release, upload the signed bundle, add notes, review and roll out internally. Open the opt-in link with the tester account. Test clean installation and upgrade over GitHub 0.1.7 without uninstalling. Review pre-launch reports, crashes, native library compatibility and any Console warnings.

For [personal accounts created after November 13, 2023](https://support.google.com/googleplay/android-developer/answer/14151465), use Closed testing with at least 12 testers continuously opted in for at least 14 days. Invite extra testers, collect genuine feedback, record fixes and apply for production access from Dashboard. Internal testing and GitHub downloads do not count toward this requirement.

## 6. Publish

Once approved, select countries and pricing, promote the tested bundle to Production, review the listing and submit for review. Monitor Android vitals and tester reports. Keep the GitHub APK workflow separate from Play uploads.
