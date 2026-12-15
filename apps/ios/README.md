# iPhone → same iPhone

This edition lets you choose a pin on the phone after setup. It requires your own Apple signing account and remote pairing record. The ZIP contains source, a local VPN profile and a build script. There is no pre-signed IPA.

**Requirements** A Mac with full Xcode compatible with your iPhone, Git, [Rust via rustup](https://rustup.rs/), a USB data cable, Wi-Fi and Clash Mi. The deployment target is iOS 17.4. The development setup used an iPhone 16 Pro Max on iOS 27.2.1. Other versions may behave differently.

## 1. Build and sign

1. Extract the source ZIP. In Terminal, type `cd ` then drag the extracted folder containing `build-bridge.sh` into Terminal and press Return. From a full clone use `cd apps/ios`.
2. Review [the bridge terms](bridge/LICENSE.md) and `build-bridge.sh`. Run `bash build-bridge.sh`. It downloads a pinned source revision, applies [Drift's changes](bridge/drift.patch) and builds the Rust library for a physical arm64 iPhone. Wait for **Bridge ready**.
3. Run `open Drift.xcodeproj`. Sign into Xcode, select the Drift target → Signing & Capabilities, choose your team and change `org.example.drift.personal` to a unique bundle identifier. Keep automatic signing enabled.
4. Connect, unlock and trust the Mac. Enable Developer Mode under **Settings → Privacy & Security** and finish the restart. Choose your iPhone in Xcode and press **⌘R**. Approve the developer profile if prompted.

## 2. Pair once

1. On the Mac use [idevice_pair](https://github.com/jkcoxson/idevice_pair/releases) with your iPhone connected. Select your USB device. Under **Remote pairing** choose **Create**, approve the request on your phone, then **Validate**.
2. Once validation succeeds, use **Save to file** for that same record. Creating another record can invalidate the first one. Transfer the exported plist privately to Files on your iPhone, for example with AirDrop. Never upload it or paste its contents into an issue.
3. In Drift use **Choose Pairing File** or **Replace Pairing Record** and select that plist. If the import option appears during Start, complete the next step first.

## 3. Connect and use

1. Transfer [Drift.yaml](Drift.yaml) to your phone. Import this YAML into **Clash Mi**, select the Drift profile and connect. Review the system VPN prompt. The profile is designed for local loopback at `10.7.0.1` and does not include a remote proxy. Other active VPNs may conflict.
2. Stay on Wi-Fi. Allow Local Network access if prompted. In Drift select a pin and tap **Start spoofing**. Keep the tunnel connected. Initial setup may download developer image files. Check Maps.
3. For a phone-only test, unplug USB while staying on Wi-Fi. Select a second pin and check Maps again. If it fails, reconnect the phone and verify the pairing and tunnel. Cellular-only startup is unverified.
4. Press **Stop** and confirm your real location before disconnecting Clash Mi. Closing the app alone may leave simulation active.

## Renewal and troubleshooting

Free Personal Team builds normally expire after seven days. Keep your Xcode project, team and identifier. Connect the phone, run **⌘R** again and confirm the new build opens. Avoid deleting the existing app. A rebuild can reuse a still-valid profile. See [Apple's developer account guide](https://developer.apple.com/help/account/basics/about-your-developer-account/).

- **Invalid plist / expected a map** — use the exported remote pairing plist in Drift. YAML belongs only in Clash Mi.
- **Pair verify failed** — validate on the Mac, export the latest working record and replace it in Drift.
- **Connection reset** — check Wi-Fi, Local Network permission and the active Clash Mi profile before changing any pairing.
- **Missing IDevice module or library** — run the bridge build from the source folder and choose a real iPhone destination.

## Credits

Adapted from [Waypoint](https://github.com/raph559/WaypointApp/tree/be9a48a88882d934d6a0e2f3e3d97d97396600d9) under [AGPL-3.0](LICENSE). Drift changes the branding, tunnel checks, pairing validation, diagnostics and serial device worker. The optional build step uses [SideInstaller by FrizzleM](https://github.com/FrizzleM/SideInstaller) via [this pinned fork](https://github.com/peixl/sideinstaller/tree/2ad2227afb82fe3b0a5b260a0d1ec48c3c86fc4b) and [idevice](https://github.com/jkcoxson/idevice). The patch builds a local static library and checks an existing pairing record without initiating a new one. See [bridge terms](bridge/LICENSE.md). This kit distributes source changes only. Keep locally linked builds for personal testing. No permission to redistribute a combined binary is implied.
