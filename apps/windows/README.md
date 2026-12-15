# Windows → iPhone

**Preview** for Windows 10/11 x64, Python 3.12 and one USB-connected iPhone running iOS 17 or later. Device compatibility is unverified.

1. Install Apple mobile device drivers through iTunes for Windows. Check that Windows recognizes the unlocked phone and tap **Trust**. Disconnect other iOS devices.
2. Install [Python 3.12](https://www.python.org/downloads/windows/) with the launcher and Tcl/Tk. Check with `py -3.12 -m tkinter`.
3. Extract the entire ZIP into a writable folder. Double-click **Start.cmd**. On the first run it downloads dependencies from PyPI into a local virtual environment. Keep the console open.
4. On the phone enable **Settings → Privacy & Security → Developer Mode**, including restart prompts. Click **Check USB**. Proceed with exactly one phone listed.
5. Click **Prepare developer image** if needed. Allow time for downloads. For tunnel or driver errors see [pymobiledevice3](https://github.com/doronz88/pymobiledevice3).
6. Choose **Single pin** or **Route**. Click the map or search by place or decimal coordinates. For routes add at least two points and choose speed. Maximum playback is six hours. Press **Apply pin / start route** and check Maps.
7. Keep USB connected and Windows awake. Use **Stop and restore GPS** before quitting. Reconnect and retry if interrupted.

The ZIP contains a Python launcher. No EXE or Apple drivers are bundled. If first-run installation fails, close Drift, remove only its generated `.venv` folder and reopen Start.cmd.
