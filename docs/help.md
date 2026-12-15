# Privacy and recovery

**Finish a session before disconnecting.** On Android use Restore GPS, on iPhone use Stop, and on desktop use the restore button with the original phone selected. Open Maps and wait for a fresh fix. If a session was interrupted, reconnect the original controller and try again. If needed restart the phone and verify before relying on GPS.

| Symptom | First check |
| --- | --- |
| Mac cannot find the device | Unlock and trust it, check Xcode pairing and copy its identifier from List devices. |
| Windows shows no device | Try a data cable and confirm the phone appears in Apple's device software. |
| Android location is unchanged | Check the mock app selection, system Location and runtime permission. Some apps use other sources. |
| iPhone setup fails | [Check the two setup files, pairing and Wi-Fi](../apps/ios/README.md). |

## Data handling

- Apple map services, desktop search providers and Android tile servers may receive your IP address, search terms or viewed map area. Android saves one plan locally when requested.
- Desktop tools may create temporary route files. A crash can leave these behind. Windows downloads Python dependencies on first use.
- The iOS app stores a private pairing record. Treat it like a password. Setup can fetch personalized developer image components from [DeveloperDiskImage](https://github.com/doronz88/DeveloperDiskImage). Review third-party software and network profiles before use.
- Keep location history, screenshots of personal places, pairing data, signing credentials, device identifiers and unredacted logs out of public issues.

Report a bug with the edition, OS version, exact steps, expected result and sanitized error message. Never upload a pairing record, even if requested.
