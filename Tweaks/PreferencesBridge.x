#import <Foundation/Foundation.h>
#import <signal.h>
#import <unistd.h>
#import "iiKitPrefs.h"

// ============================================================================
// PreferencesBridge.x — iiKit
// Restarts SpringBoard when the Settings page asks for a respring, and shares
// the app-side switches with sandboxed apps.
// ============================================================================

static void iiKitRespringNotificationCallback(CFNotificationCenterRef center,
                                                  void *observer,
                                                  CFStringRef name,
                                                  const void *object,
                                                  CFDictionaryRef userInfo) {
    kill(getpid(), SIGKILL);
}

%ctor {
    @autoreleasepool {
        NSString *bundleID = [[NSBundle mainBundle] bundleIdentifier];
        if (![bundleID isEqualToString:@"com.apple.springboard"]) return;

        iiKitPublishAppPrefs();

        CFNotificationCenterAddObserver(CFNotificationCenterGetDarwinNotifyCenter(),
                                        NULL,
                                        iiKitRespringNotificationCallback,
                                        CFSTR("com.iiemb.iikit/respring"),
                                        NULL,
                                        CFNotificationSuspensionBehaviorDeliverImmediately);
    }
}
