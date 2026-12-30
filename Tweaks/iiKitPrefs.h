#import <Foundation/Foundation.h>
#import <notify.h>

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

// Sandboxed apps (Phone, InCallService, most others) may not read the iiKit
// domain, so every key looks unset there. SpringBoard publishes the switches
// that apps need as bits of a Darwin notification's state, which apps can read.
#define iiKitAppPrefsStateName "com.iiemb.iikit/appprefs"

// Keys read outside SpringBoard; the index is the bit number (max 64).
static inline NSArray<NSString *> *iiKitAppPrefKeys(void) {
    return @[iiKitPrefTransparentHomeBar, iiKitPrefOLEDKeyboard, iiKitPrefSilentPhoneKeypad];
}

// Call once from SpringBoard. The token is kept registered on purpose: notifyd
// drops the state when the last registration for the name goes away.
static inline void iiKitPublishAppPrefs(void) {
    uint64_t state = 0;
    NSArray<NSString *> *keys = iiKitAppPrefKeys();
    for (NSUInteger i = 0; i < keys.count; i++) {
        if ([iiKitPrefObject(keys[i]) boolValue]) state |= 1ULL << i;
    }
    int token = NOTIFY_TOKEN_INVALID;
    if (notify_register_check(iiKitAppPrefsStateName, &token) == NOTIFY_STATUS_OK) {
        notify_set_state(token, state);
    }
}

static inline BOOL iiKitPublishedAppPrefEnabled(NSString *key) {
    NSUInteger bit = [iiKitAppPrefKeys() indexOfObject:key];
    if (bit == NSNotFound) return NO;
    int token = NOTIFY_TOKEN_INVALID;
    if (notify_register_check(iiKitAppPrefsStateName, &token) != NOTIFY_STATUS_OK) return NO;
    uint64_t state = 0;
    uint32_t status = notify_get_state(token, &state);
    notify_cancel(token);
    return status == NOTIFY_STATUS_OK && ((state >> bit) & 1);
}

// Every option is off until the user turns it on. Upgrades from versions
// that defaulted to on get those values saved by layout/DEBIAN/postinst.
static inline BOOL iiKitPrefEnabled(NSString *key) {
    id value = iiKitPrefObject(key);
    return value ? [value boolValue] : iiKitPublishedAppPrefEnabled(key);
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
