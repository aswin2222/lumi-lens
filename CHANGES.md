# What changed in this version (3.0.0)

- **New name:** Lumi Lens everywhere. The package id stays `com.example.lens_vaani`.
- **New look:** every screen, a floating tab bar, and one icon family (`ui.dart`, `tab_bar.dart`, `figure.dart`).
- **Arena:** offline challenges between phones (`lib/arena/`, `NearbyRadio.kt`). New Android permissions: Bluetooth, nearby Wi-Fi and location, used only to find phones close by.
- **Coach:** new counting engine for seven exercises (`coach.dart`, `pose_camera.dart`).
- **VisionGuard:** three models for people, vehicles, furniture, ground, stairs, water, potholes and open manholes (`guard_*.dart`, `assets/models/`), and a simpler screen. All earlier settings are still there.
- **My words:** wallet cards, a page per word, and the online room under **Friends found**.
- **Server:** code and database are unchanged. Only the text of `web/app/index.html` changed, so a new deploy is optional.
- **Tests:** `flutter test` runs 145 tests.

The older app is signed with another key, so uninstall it before installing `LumiLens.apk`.
