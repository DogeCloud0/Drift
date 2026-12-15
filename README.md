![Drift — GPS simulation for personal devices](docs/banner.svg)

A personal project by [@DogeCloud0](https://github.com/DogeCloud0) for testing how apps respond to a different location. Pick a point on the map, try a route where supported, then restore GPS.

## Choose your setup

| Control from | Changes location on | Download | Guide |
| --- | --- | --- | --- |
| Android phone | The same Android phone | [Android APK](https://github.com/DogeCloud0/Drift/raw/refs/heads/main/downloads/Drift-Android.apk) | [Install and select Drift](apps/android/README.md) |
| iPhone | The same iPhone | [iOS source kit](https://github.com/DogeCloud0/Drift/raw/refs/heads/main/downloads/Drift-iOS-source.zip) | [Sign, pair and connect](apps/ios/README.md) |
| Mac | Connected iPhone | [macOS ZIP](https://github.com/DogeCloud0/Drift/raw/refs/heads/main/downloads/Drift-macOS.zip) | [Connect through Xcode](apps/macos/README.md) |
| Windows PC | Connected iPhone | [Windows ZIP](https://github.com/DogeCloud0/Drift/raw/refs/heads/main/downloads/Drift-Windows.zip) | [Connect through USB](apps/windows/README.md) |

Already downloaded the repository? The same files are in [downloads](downloads/). Compare their [SHA-256 checksums](downloads/SHA256SUMS) before installing.

Those checksums ship next to the files they describe, so they prove a download arrived intact — not who built it. The signing key is the anchor that carries across releases. Check the Android APK with `apksigner verify --print-certs Drift-Android.apk` and expect:

```
70:D8:0A:28:80:52:9C:2F:56:B3:48:D9:EA:67:2A:33:DA:7C:1A:C3:97:73:0C:9D:6D:75:12:63:6D:FC:E0:C1
```

Android refuses an update signed by a different key, so a mismatch means the file did not come from this project. The macOS app is ad hoc signed and has no such identity — build it from `apps/macos/Source` if you would rather not trust a prebuilt binary.

## What works where

| Feature | Android | iPhone | macOS | Windows |
| --- | :---: | :---: | :---: | :---: |
| Single pin | Yes | Yes | Yes | Yes |
| Multi-stop route and speed | Yes | — | Yes | Yes |
| Operate without a computer | Yes | After setup¹ | — | — |
| Restore GPS | Restore GPS | Stop | Restore GPS | Restore |

¹ iPhone setup requires a Mac, Xcode, your own signing identity, a private remote pairing record and Clash Mi. Signing expires. The setup was tested over Wi-Fi with a Mac attached. Fully disconnected operation still needs verification.

Routes join points directly and do not follow roads. Android marks simulated fixes as mock locations. Apps may use other signals or ignore simulated coordinates.

## First test

1. Follow the guide for your platform. Use a device you own or have permission to test.
2. Choose an easily recognizable point away from your current position. Try a single pin first.
3. Start simulation and check the location in a map app.
4. **Stop simulation before disconnecting or closing Drift.** Check that your real position returns. Clearing a pin only edits the map.

Simulation may affect other apps. Avoid navigation and safety-critical tasks during testing. Keep pairing files private.

## Project status

This is a beta. Android passed build, signing and route checks. The macOS app is ad hoc signed for Apple silicon. Windows is a Python preview. Both desktop editions still need end-to-end phone testing. The private iOS development build accepted set and clear commands and reconnected after relaunch. The public source kit requires your own build.

[Release notes](CHANGELOG.md) · [Privacy and troubleshooting](docs/help.md) · [Build and publish](docs/maintainers.md) · [Licenses and credits](LICENSE.md)
