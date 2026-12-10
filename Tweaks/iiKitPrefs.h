#import <Foundation/Foundation.h>

// ============================================================================
// iiKitPrefs.h — shared preference keys and accessor
// Preferences are stored in the com.iiemb.iikit domain so the tweak and
// the Settings bundle share them on both rootless and roothide jailbreaks.
// Settings saved by the old AIOTweaks package (com.iiemb.aiotweaks) are still
// honored until they are copied into the new domain.
// ============================================================================

#define iiKitPrefsDomain       @"com.iiemb.iikit"
#define iiKitLegacyPrefsDomain @"com.iiemb.aiotweaks"

#define iiKitPrefHomeScreenLabels         @"HomeScreenLabels"
#define iiKitPrefHomeScreenTodayView      @"HomeScreenTodayView"
#define iiKitPrefAppLibrarySwipe          @"AppLibrarySwipe"
#define iiKitPrefAppLibraryDockIcon       @"AppLibraryDockIcon"
#define iiKitPrefLockScreenQuickActions   @"LockScreenQuickActions" // legacy: both buttons
#define iiKitPrefLockScreenFlashlight     @"LockScreenFlashlightButton"
#define iiKitPrefLockScreenCamera         @"LockScreenCameraButton"
#define iiKitPrefLockScreenPageSwipes     @"LockScreenPageSwipes"
#define iiKitPrefLockScreenPosterSwitcher @"LockScreenPosterSwitcher"
#define iiKitPrefLockScreenCameraPrewarm  @"LockScreenCameraPrewarm"
#define iiKitPrefTransparentDock          @"TransparentDock"
#define iiKitPrefTransparentHomeBar       @"TransparentHomeBar"
#define iiKitPrefDoubleTapSleep           @"DoubleTapSleep"
#define iiKitPrefAppSwitcherCloseAll      @"AppSwitcherCloseAll"
#define iiKitPrefOLEDKeyboard             @"OLEDKeyboard"
#define iiKitPrefSilentPhoneKeypad        @"SilentPhoneKeypad"
#define iiKitPrefURLLauncher              @"URLLauncher"

// Reads a key from the iiKit domain, falling back to the legacy AIOTweaks domain.
static inline id iiKitPrefObject(NSString *key) {
    id value = [[[NSUserDefaults alloc] initWithSuiteName:iiKitPrefsDomain] objectForKey:key];
    if (value) return value;
    return [[[NSUserDefaults alloc] initWithSuiteName:iiKitLegacyPrefsDomain] objectForKey:key];
}

// Every option is off until the user turns it on. Upgrades from versions
// that defaulted to on get those values saved by layout/DEBIAN/postinst.
static inline BOOL iiKitPrefEnabled(NSString *key) {
    id value = iiKitPrefObject(key);
    return value ? [value boolValue] : NO;
}

// Like iiKitPrefEnabled, but a missing key inherits fallbackKey's value. Used when
// one switch was split into several so old settings carry over.
static inline BOOL iiKitPrefEnabledWithFallback(NSString *key, NSString *fallbackKey) {
    id value = iiKitPrefObject(key);
    if (!value) value = iiKitPrefObject(fallbackKey);
    return value ? [value boolValue] : NO;
}

// Copies AIOTweaks settings into the iiKit domain without overwriting newer values.
static inline void iiKitMigrateLegacyPrefs(void) {
    NSDictionary *legacy = [[[NSUserDefaults alloc] initWithSuiteName:iiKitLegacyPrefsDomain] dictionaryRepresentation];
    NSUserDefaults *defaults = [[NSUserDefaults alloc] initWithSuiteName:iiKitPrefsDomain];
    NSArray<NSString *> *keys = @[
        iiKitPrefHomeScreenLabels, iiKitPrefHomeScreenTodayView,
        iiKitPrefLockScreenQuickActions, iiKitPrefLockScreenPageSwipes,
        iiKitPrefLockScreenPosterSwitcher, iiKitPrefLockScreenCameraPrewarm,
        iiKitPrefTransparentDock, iiKitPrefTransparentHomeBar,
        iiKitPrefDoubleTapSleep, iiKitPrefAppSwitcherCloseAll,
        iiKitPrefOLEDKeyboard, iiKitPrefSilentPhoneKeypad, iiKitPrefURLLauncher,
    ];
    for (NSString *key in keys) {
        id value = legacy[key];
        if (value && ![defaults objectForKey:key]) [defaults setObject:value forKey:key];
    }

    // The single "Remove Flashlight & Camera Buttons" switch became two switches.
    for (NSString *key in @[iiKitPrefLockScreenFlashlight, iiKitPrefLockScreenCamera]) {
        if (![defaults objectForKey:key] && iiKitPrefObject(iiKitPrefLockScreenQuickActions)) {
            [defaults setBool:iiKitPrefEnabled(iiKitPrefLockScreenQuickActions) forKey:key];
        }
    }
}
