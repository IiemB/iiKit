# AI Agent Guidelines (`agents.md`)

This document defines the workflow, build rules, and coding conventions for AI agents working on **iiKit**.

## 1. Build & Packaging Rules
- **Rootless & Roothide Only**:
  - Never configure or build for legacy rootful (`iphoneos-arm`).
  - Always keep `THEOS_PACKAGE_SCHEME = rootless` and `ARCHS = arm64 arm64e` in `Makefile`.
  - The `after-package` rule in `Makefile` automatically generates the `iphoneos-arm64e` (roothide) `.deb` alongside Theos's `iphoneos-arm64` (rootless) `.deb`.
- **Building Packages**:
  ```bash
  make clean package FINALPACKAGE=1
  ```
- **Verification**:
  - After adding or modifying hooks, always run a clean build (`make clean package FINALPACKAGE=1`) and verify both `.deb` packages are emitted in `packages/`:
    - `com.iiemb.iikit_<version>_iphoneos-arm64.deb`
    - `com.iiemb.iikit_<version>_iphoneos-arm64e.deb`

## 2. Code Organization & Modularity
- **Entry Point (`Tweak.x`) & Modular Files (`Tweaks/*.x`)**:
  - Small or SpringBoard-specific hooks can live directly in `Tweak.x` or be split into feature-specific `.x` files inside `Tweaks/` (e.g., `Tweaks/NoIconLabels.x`, `Tweaks/StatusBar.x`).
  - The `Makefile` automatically compiles `Tweak.x` and any `Tweaks/*.x` or `Tweaks/*.xm` files.
- **Process Filtering (`iiKit.plist` & `%ctor`)**:
  - If a new feature hooks a process other than `SpringBoard` (e.g., `UIKit` across apps, `Preferences`, or specific third-party bundle IDs):
    1. Update `iiKit.plist` if additional bundle/class filters are needed.
    2. Use Logos `%group` blocks (e.g., `%group SpringBoardHooks`, `%group AppHooks`) and selectively initialize them inside `%ctor` by checking `[[NSBundle mainBundle].bundleIdentifier ...]` or process name so SpringBoard hooks never execute inside unrelated apps or daemons.
- **Feature Toggles (`Tweaks/iiKitPrefs.h` & `prefs/`)**:
  - Every feature module must gate its `%init(...)` with `iiKitPrefEnabled(iiKitPref<Feature>)` and declare the key in `Tweaks/iiKitPrefs.h`.
  - Add the matching switch in `prefs/iiKitPrefsListController.m`; all keys default to `OFF` (`iiKitPrefEnabled` returns `NO` for a missing key). Upgrades from versions before 1.0.3, which defaulted to `ON`, get the old keys saved as `ON` by `layout/DEBIAN/postinst`; add nothing there for new keys.
  - If the feature runs outside SpringBoard, also add its key to `iiKitAppPrefKeys()` in `Tweaks/iiKitPrefs.h`. Sandboxed apps cannot read the `com.iiemb.iikit` domain; SpringBoard publishes those switches to them through Darwin notify state.
  - Preference changes apply after a respring (`PreferencesBridge.x` handles the Settings respring button).
- **Control Center Module (`controlcenter/`)**:
  - The 1×1 tile is a separate `bundle.mk` target installed to `/Library/ControlCenter/Bundles` and requires **CCSupport**; declare both bundles through the single `BUNDLE_NAME` list and one `bundle.mk` include.
  - Module size comes from the `CCSModuleSize` key (Portrait/Landscape `1×1`) in `controlcenter/Resources/Info.plist`.
  - `ControlCenterUIKit` has no link stub, so the bundle links with `-undefined dynamic_lookup` and is resolved against SpringBoard at load time.

## 3. Roothide & Rootless Path Compatibility
- **Avoid Hardcoded `/var/jb` Paths**:
  - Because this tweak runs on both Dopamine Rootless (`/var/jb`) and Dopamine-roothide (`.jbroot-*`), never hardcode `/var/jb/...` in Objective-C/C code.
  - When referencing tweak resources or preferences on disk, use `rootless.h` / `roothide` path resolution helpers (`jbroot(...)`) or store preferences via `NSUserDefaults` (`initWithSuiteName:`).

## 4. Documentation Maintenance
- Whenever a new feature or hook is added to `iiKit`:
  1. Document the feature and hooked classes in `context.md` under **Implemented Features**.
  2. Bump `Version` in `control` if requested by the user.

## 5. Publishing
- `make publish` runs a clean release build and copies both `.deb` files plus `depiction/` (`info.json`, `description.md`, `changelog.md`) into the tweak repo (`TWEAK_REPO`, set in the uncommitted `.env`; see `.env.example`), then runs its `build.py`.
- When bumping `Version`, add the new version at the top of `depiction/changelog.md`.
- Deploying the site (`./build.sh` and pushing `iiemb.github.io/`) is a separate step in the profile project; only do it when asked.
- Never commit local paths (home directory, project folders). Machine-specific values such as `THEOS` and `TWEAK_REPO` belong in `.env`.
