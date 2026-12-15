# Android → same Android phone

Requires Android 8.0 or later and a current Android System WebView. No computer or VPN is required after installation.

1. Download **Drift-Android.apk** to the phone and open it. If prompted, allow your browser or file manager to install this APK. You can revoke that permission immediately afterward.
2. In **Settings → About phone**, tap **Build number** seven times. On some phones it is under Software information.
3. In **Developer options → Select mock location app**, choose **Drift**. Turn on system Location.
4. Open Drift. Under **Setup**, allow notifications for the stop shortcut. Choose **Single pin** and tap the map or enter decimal latitude, longitude and tap **Add**. Press **Start**. Grant location while using the app and press Start again.
5. For **Route**, add two or more stops in order and select 5, 15, 40 or 80 km/h. Press **Start**. The route holds the last stop. **Save** stores one plan locally and replaces the previous plan.
6. Tap **Restore GPS** in Drift or its notification. Check Maps. To disable mock access completely, select **None** under Select mock location app.

Android marks fixes as simulated. Apps may ignore them. Map tiles require internet. If the screen goes blank, check Android System WebView. If the APK conflicts with a previous installation, check the signing key before removing anything.

## Build from source

Use JDK 17, Android SDK platform 35, build-tools 35.0.1 and zip on macOS or Linux. Set JAVA_HOME, BT (absolute build-tools directory), ANDROID_JAR (absolute path to platforms/android-35/android.jar), KEYSTORE (your own single-key keystore) and PASSFILE (absolute path to a file containing the keystore password). Keep both private files outside this repository. Run `bash build.sh` from this folder. An APK signed with a different key cannot update this beta in place.

Map data © [OpenStreetMap contributors](https://www.openstreetmap.org/copyright). [Leaflet 1.9.4 license](assets/LICENSE).
