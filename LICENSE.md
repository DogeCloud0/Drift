# Licensing and attribution

Drift is a personal project by @DogeCloud0. Individual components retain their own terms.

## Original Drift work

MIT License

Copyright (c) 2026 DogeCloud0

Permission is hereby granted, free of charge, to any person obtaining a copy of the original Drift Android, macOS and Windows code and accompanying project documentation and tools (the "Software"), to deal in the Software without restriction, including without limitation the rights to use, copy, modify, merge, publish, distribute, sublicense, and/or sell copies of the Software, and to permit persons to whom the Software is furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE.

## Other components

- The iOS app derives from [Waypoint](https://github.com/raph559/WaypointApp). Its source and Drift's changes to the app are under [AGPL-3.0](apps/ios/LICENSE).
- The separate build-time patch for [SideInstaller by FrizzleM](https://github.com/FrizzleM/SideInstaller) is subject to [its license](apps/ios/bridge/LICENSE.md). `build-bridge.sh` fetches a [pinned fork](https://github.com/peixl/sideinstaller/tree/2ad2227afb82fe3b0a5b260a0d1ec48c3c86fc4b) rather than the upstream repository; both the fork and Drift's changes are documented in the [iOS guide](apps/ios/README.md). No SideInstaller release or compiled iOS bridge is distributed.
- [Leaflet](https://leafletjs.com) retains its [BSD license](apps/android/assets/LICENSE). Map data © [OpenStreetMap contributors](https://www.openstreetmap.org/copyright).
- [pymobiledevice3](https://github.com/doronz88/pymobiledevice3), [TkinterMapView](https://github.com/TomSchimansky/TkinterMapView), Clash Mi, idevice_pair and Apple tooling are external dependencies. Their respective licenses apply.
