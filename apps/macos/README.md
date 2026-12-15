# macOS → iPhone

**Requires** Apple silicon, macOS 14+, full Xcode compatible with your phone and a USB data cable.

1. Install and open Xcode. In **Settings → Locations**, select its command line tools. In Terminal run `xcrun devicectl help device simulate location`. Check for `coordinate`, `route` and `clear`.
2. Connect and unlock your iPhone. Trust the Mac, pair in Xcode, then enable **Settings → Privacy & Security → Developer Mode** on the phone. Complete the restart prompts.
3. Extract the macOS ZIP. Open **Drift.app**. The beta is ad hoc signed and unnotarized. If blocked, review the source and build locally from the extracted folder with `sh Source/build.sh`, then `open Drift.app`.
4. Click **List devices**. Copy the **Identifier** of your iPhone into the device field. Two similar phone names can be ambiguous.
5. Choose **Single pin**, search or click the map and press **Set location**. For **Route**, add two or more stops in order, select speed and press **Start route**.
6. Keep the Mac awake and the cable connected. Select **Restore GPS** before quitting. Verify in Maps.

If the phone is missing, confirm it is ready in Xcode first. After an interruption reconnect, select the same identifier and restore again.
