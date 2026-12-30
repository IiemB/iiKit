# iiKit — Project Context (`context.md`)

## Overview
**iiKit** (`com.iiemb.iikit`) is a personal All-In-One iOS jailbreak tweak project targeting modern **Rootless** (`iphoneos-arm64`) and **Roothide / Dopamine-roothide** (`iphoneos-arm64e`) jailbreaks on iOS 15.0+.

## Target Environment
- **Supported Jailbreaks**:
  - **Rootless** (`iphoneos-arm64`): Dopamine, palera1n rootless (`/var/jb` prefix).
  - **Roothide** (`iphoneos-arm64e`): Dopamine-roothide (`.jbroot` relative staging with `@loader_path/.jbroot/...` rpaths).
  - *Note*: Legacy rootful (`iphoneos-arm`) is intentionally excluded.
- **Architectures**: `arm64` and `arm64e` (PAC-enabled devices).
- **Minimum iOS Deployment Target**: iOS `15.0` (compiled against latest Xcode `iPhoneOS.sdk`).
- **Hooking Library**: `CydiaSubstrate` / `ElleKit` (`mobilesubstrate`).

## Repository Structure
```text
iiKit/
├── Makefile          # Theos build configuration (rootless + automatic roothide packaging)
├── control           # Debian package metadata (com.iiemb.iikit)
├── iiKit.plist   # MobileSubstrate/ElleKit injection filter
├── Tweak.x           # Index overview (all active modules live in Tweaks/*.x)
├── Tweaks/           # Modular Logos (.x) feature files auto-compiled by Makefile
│   ├── iiKitPrefs.h
│   ├── PreferencesBridge.x
│   ├── HomeScreenLabels.x
│   ├── HomeScreenTodayView.x
│   ├── LockScreen.x
│   ├── Transparency.x
│   ├── DoubleTapSleep.x
│   ├── PhoneKeypad.x
│   ├── AppSwitcher.x
│   └── OLEDKeyboard.x
├── prefs/            # Settings preference bundle (iiKitPrefs)
├── controlcenter/    # Control Center module bundle (iiKitURLLauncher)
├── layout/           # PreferenceLoader entry for Settings
├── packages/         # Output directory for built .deb packages
├── context.md        # Project architecture, target environment, and feature inventory
└── agents.md         # Instructions and conventions for AI coding agents
```

## Implemented Features
1. **Home Screen Clean Labels & Dots (`Tweaks/HomeScreenLabels.x`)**:
   - Hides all Home Screen and Dock app icon labels (`SBIconView`).
   - Hides all closed and open folder title labels (`SBIconView`, `SBFolderTitleTextField`).
   - Removes all icon label accessory dots, including:
     - **TestFlight / Beta** indicator dot (`SBApplication`, `SBApplicationIcon`, `SBIconView`).
     - **Recently Updated** blue dot and cloud/offload accessories (`SBIconLabelImageParametersBuilder`, `SBIconLabelImageParameters`).
2. **Lock Screen Clean Controls & Swipe Lock (`Tweaks/LockScreen.x`)**:
   - Removes the Lock Screen **Flashlight** and **Camera** quick action buttons, each with its own switch (`LockScreenFlashlightButton`, `LockScreenCameraButton`; both inherit the legacy `LockScreenQuickActions` value when unset) (`CSQuickActionsViewController`, `SBDashBoardQuickActionsViewController`, `CSQuickActionsView`, `CSQuickActionControlView`). On iOS 18+ controls are told apart by slot: leading = Flashlight, trailing = Camera.
   - Disables **Today View** (swipe right on Lock Screen) and **Camera** (swipe left on Lock Screen) (`CSCoverSheetViewController`, `SBDashBoardPolicyBasedBehaviorProvider`, `SBMainDisplayPolicyAggregator`, `SBDashBoardViewController`).
   - Disables Lock Screen camera pre-warming (`SBCameraPrewarmManager`) when touching the right edge.
   - Disables the iOS 16+ **touch-and-hold Lock Screen wallpaper/poster switcher** (`-[CSCoverSheetViewController _setupPosterSwitcherGestureRecognizer]` & `-[CSCoverSheetViewController _handlePosterSwitcherActivation:]`).
3. **Transparent Dock & Global Home Bar (`Tweaks/Transparency.x`)**:
   - **Transparent Dock**: Hides the Home Screen and Floating Dock background blur/platter (`SBDockView`, `SBFloatingDockPlatterView`).
   - **Transparent Home Bar Across All Apps & Lock Screen**: Hides the bottom Home Indicator pill across `SpringBoard` Home Screen, App Switcher, Lock Screen (CoverSheet), and all `UIKit` apps (`CSHomeAffordanceView`, `CSHomeAffordanceViewController`, `CSTeachableMomentsContainerView`, `SBDashBoardTeachableMomentsContainerView`, `SBHomeGrabberView`, `SBFHomeGrabberView`, `MTLumaDodgePillView`) while preserving all swipe gestures.
4. **Double-Tap to Sleep (`Tweaks/DoubleTapSleep.x`)**:
   - Double-tap empty space on the **Home Screen** (`SBIconListView`) or **Lock Screen** (`CSCoverSheetView` / `CSMainPageView`) to immediately lock/sleep the device (`_simulateLockButtonPress` / `SBLockScreenManager`).
   - Automatically ignores double-taps on icons, folders, widgets, notifications, media controls, and buttons.
5. **Silent Phone Keypad (`Tweaks/PhoneKeypad.x`)**:
   - Disables DTMF keypad button tones when dialing in the **Phone** app (`com.apple.mobilephone` / `com.apple.InCallService`) via `PHAbstractDialerViewController`, `DialerController`, `TPDialerSoundController`, `TPPhonePad`, and `TPDialerNumberPad`.
6. **App Switcher Swipe Down to Close All Apps (`Tweaks/AppSwitcher.x`)**:
   - Swiping/pulling down on any app card in the App Switcher (`SBFluidSwitcherItemContainer`) closes all open apps (`SBMainSwitcherViewController` / `SBMainSwitcherControllerCoordinator` / `SBFluidSwitcherViewController`) and triggers haptic feedback (`UIImpactFeedbackGenerator` + `UINotificationFeedbackGenerator`).
7. **OLED Black Keyboard (`Tweaks/OLEDKeyboard.x`)**:
   - Forces dark keyboard rendering (`-[UIKBRenderConfig setLightKeyboard:NO]`) and pure `#000000` OLED black backgrounds on `UIKeyboard` and `UIKeyboardDockView` across all apps (based on `Easy-Z/BARK`).
8. **Disabled Home Screen Today View (`Tweaks/HomeScreenTodayView.x`)**:
   - Removes the Home Screen **Today View** (the leftmost widget page reached by swiping right) (`SBRootFolderController`, `SBRootFolderView`).
   - Handles both the single leading custom view (iOS 15–17) and the indexed leading custom view list introduced in iOS 18 (`leadingCustomViewControllers`).
   - Disables the leading-edge Home Screen overlay/sidebar Today View on iPad and newer iOS versions (`SBHomeScreenOverlayController`).
9. **Control Center "Open URL" Tile (`controlcenter/`)**:
   - Ships a 1×1 Control Center module (`iiKitURLLauncher.bundle`) installed to `Library/ControlCenter/Bundles`, loaded by **CCSupport** (`com.opa334.ccsupport`).
   - Tapping the tile opens the URL configured in Settings → iiKit; bare hosts are upgraded to `https://` and custom schemes (`prefs:`, `shortcuts:`, `mailto:`) pass through unchanged.
   - Implemented as a `CCUIToggleModule` that always reports "off", so the tile acts as a momentary action button and springs back.
   - If no URL is set, the tile opens the iiKit settings page instead.
10. **App Library Drawer (`Tweaks/AppLibrary.x`, `applibrary/`)**:
   - On iPhone (iOS 15+) the App Library is an overlay presented when the user over-scrolls the last icon page, not a scroll page.
   - **Disable App Library Swipe**: `-[SBRootFolderView _shouldIgnoreOverscrollOnLastPageForOrientation:]` returns `YES`; the over-scroll callbacks on `SBIconController` (`iconManager:rootFolderController:didOverscrollOnLastPageByAmount:` / `didEndOverscrollOnLastPageWithVelocity:translation:`) are dropped as a backup.
   - **App Library Dock Icon**: ships a placeholder app (`iiKitAppLibrary.app`, `com.iiemb.iikit.applibrary`) for the Dock. `-[SBIconView _handleTap]` intercepts taps on it and calls `-[SBIconController presentLibraryFromOverlayControllerAnimated:completion:]`. In jiggle mode the tap behaves normally.
   - When the Dock icon switch is off, the placeholder app is hidden (`-[SBApplicationInfo hasHiddenTag]`, `-[SBIconModel isIconVisible:]`).
   - `layout/DEBIAN/postinst` and `prerm` register and unregister the app with `uicache` (rootless `/var/jb/Applications`, roothide `/Applications` inside the jailbreak root). The roothide `after-package` step copies both scripts.
   - Verified on iOS 16.1.2 (Dopamine roothide).

## Preferences
- **Settings → iiKit** page (`prefs/`, installed as `iiKitPrefs.bundle` via PreferenceLoader) with its own icon (`prefs/Resources/icon.png`, `@2x`, `@3x`).
- Every feature has its own switch; all default to **OFF** on a fresh install. When upgrading from a version before 1.0.3 (which defaulted to ON), `layout/DEBIAN/postinst` saves ON for the pre-1.0.3 switches that were never changed, so existing setups keep working.
  - Home Screen: icon labels/dots, Today View page.
  - App Library: disable swipe, Dock icon.
  - Lock Screen: quick actions, Today View/Camera swipes, wallpaper switcher, camera prewarm.
  - Appearance: transparent Dock, transparent Home Bar, OLED keyboard.
  - Gestures: double-tap to sleep, App Switcher swipe-down close all.
  - Phone: silent keypad.
  - Control Center: text field for the **tile URL** (applies immediately, no respring needed).
- Preferences are stored in the `com.iiemb.iikit` `NSUserDefaults` suite (no hardcoded `/var/jb` path). Values saved by the old AIOTweaks package (`com.iiemb.aiotweaks`) are read as a fallback and copied into the new suite when the Settings page opens (`iiKitMigrateLegacyPrefs`). The package `Replaces`/`Conflicts`/`Provides` `com.iiemb.aiotweaks` so it upgrades cleanly.
- Sandboxed apps (including Phone and InCallService) cannot read that suite. At launch SpringBoard publishes the app-side switches (`iiKitAppPrefKeys`: Home Bar, OLED keyboard, silent keypad) as the state of the Darwin notification `com.iiemb.iikit/appprefs`, and `iiKitPrefEnabled` falls back to it.
- Apply after a respring; the page includes a **Respring Now** button (`PreferencesBridge.x` restarts SpringBoard via Darwin notification).

## Build Output
Running `make package FINALPACKAGE=1` produces two `.deb` archives in `packages/`:
- `com.iiemb.iikit_<version>_iphoneos-arm64.deb` (Rootless `/var/jb`)
- `com.iiemb.iikit_<version>_iphoneos-arm64e.deb` (Roothide relative `/` with `@loader_path/.jbroot` `LC_RPATH`)

Both packages install:
- `iiKit.dylib` + filter plist in `Library/MobileSubstrate/DynamicLibraries`
- `iiKitPrefs.bundle` in `Library/PreferenceBundles`
- `iiKitURLLauncher.bundle` in `Library/ControlCenter/Bundles`
- `iiKit.plist` in `Library/PreferenceLoader/Preferences` (Settings entry)
