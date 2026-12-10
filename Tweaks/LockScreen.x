#import <UIKit/UIKit.h>
#import <objc/runtime.h>
#import "iiKitPrefs.h"

// ============================================================================
// LockScreen.x — iiKit
// 1. Removes Lock Screen Flashlight and/or Camera quick action buttons (separate toggles)
// 2. Disables Lock Screen Today View (swipe right) and Camera (swipe left)
// ============================================================================

static inline UIView *safeGetViewIvarLS(id obj, const char *ivarName) {
    if (!obj || !ivarName) return nil;
    Ivar ivar = class_getInstanceVariable([obj class], ivarName);
    if (!ivar) return nil;
    id val = object_getIvar(obj, ivar);
    return [val isKindOfClass:[UIView class]] ? (UIView *)val : nil;
}

@interface CSQuickActionsView : UIView
@property (nonatomic, retain) UIView *flashlightButton;
@property (nonatomic, retain) UIView *cameraButton;
@end

@interface SBDashBoardQuickActionsView : UIView
@property (nonatomic, retain) UIView *flashlightButton;
@property (nonatomic, retain) UIView *cameraButton;
@end

@interface CSQuickActionControlView : UIView
@end

static BOOL iikHideFlashlight = NO;
static BOOL iikHideCamera = NO;

static inline void iikHideQuickActionButton(UIView *button) {
    if (!button) return;
    button.hidden = YES;
    button.alpha = 0.0;
    button.userInteractionEnabled = NO;
}

%group SpringBoardLockScreenQuickActions

// ----------------------------------------------------------------------------
// 1. Remove Flashlight and/or Camera Quick Action Buttons on Lock Screen
//    Each button has its own switch; the whole container is only hidden
//    when both are removed.
// ----------------------------------------------------------------------------

// iOS 13–17+ CoverSheetUI Quick Actions ViewController
%hook CSQuickActionsViewController

+ (BOOL)deviceSupportsButtons {
    return (iikHideFlashlight && iikHideCamera) ? NO : %orig;
}

- (BOOL)hasFlashlight {
    return iikHideFlashlight ? NO : %orig;
}

- (BOOL)hasCamera {
    return iikHideCamera ? NO : %orig;
}

%end

// Legacy/Wrapper SBDashBoard Quick Actions ViewController
%hook SBDashBoardQuickActionsViewController

+ (BOOL)deviceSupportsButtons {
    return (iikHideFlashlight && iikHideCamera) ? NO : %orig;
}

- (BOOL)hasFlashlight {
    return iikHideFlashlight ? NO : %orig;
}

- (BOOL)hasCamera {
    return iikHideCamera ? NO : %orig;
}

%end

// Fallback view-level hiding in case CSQuickActionsView is instantiated
%hook CSQuickActionsView

- (void)layoutSubviews {
    %orig;
    if (iikHideFlashlight && iikHideCamera) {
        self.hidden = YES;
        self.alpha = 0.0;
        self.userInteractionEnabled = NO;
    }
    if (iikHideFlashlight) iikHideQuickActionButton(safeGetViewIvarLS(self, "_flashlightButton"));
    if (iikHideCamera) iikHideQuickActionButton(safeGetViewIvarLS(self, "_cameraButton"));
}

- (void)_layoutQuickActionButtons {
    %orig;
    if (iikHideFlashlight && iikHideCamera) {
        self.hidden = YES;
        self.alpha = 0.0;
    }
    if (iikHideFlashlight) iikHideQuickActionButton(safeGetViewIvarLS(self, "_flashlightButton"));
    if (iikHideCamera) iikHideQuickActionButton(safeGetViewIvarLS(self, "_cameraButton"));
}

%end

// iOS 18+ Customizable Lock Screen Quick Action Controls (PosterBoard / Controls)
// The controls are generic, so the slot decides: the leading slot is the
// Flashlight by default and the trailing slot is the Camera.
%hook CSQuickActionControlView

- (void)layoutSubviews {
    %orig;
    BOOL hide = iikHideFlashlight && iikHideCamera;
    if (!hide && self.window) {
        CGPoint center = [self convertPoint:CGPointMake(CGRectGetMidX(self.bounds), CGRectGetMidY(self.bounds))
                                     toView:self.window];
        BOOL onLeft = center.x < CGRectGetMidX(self.window.bounds);
        BOOL rtl = self.effectiveUserInterfaceLayoutDirection == UIUserInterfaceLayoutDirectionRightToLeft;
        BOOL leading = rtl ? !onLeft : onLeft;
        hide = leading ? iikHideFlashlight : iikHideCamera;
    }
    if (hide) iikHideQuickActionButton(self);
}

%end

%end // group SpringBoardLockScreenQuickActions

%group SpringBoardLockScreenPageSwipes

// ----------------------------------------------------------------------------
// 2. Disable Lock Screen Today View (Left Page) & Camera (Right Page) Swipes
// ----------------------------------------------------------------------------

// Main CoverSheet View Controller (iOS 13–17+)
%hook CSCoverSheetViewController

- (BOOL)_isTodayViewEnabled {
    return NO;
}

- (BOOL)isTodayViewEnabled {
    return NO;
}

- (BOOL)_shouldShowTodayView {
    return NO;
}

- (BOOL)_isCameraPageEnabled {
    return NO;
}

- (BOOL)isCameraPageEnabled {
    return NO;
}

- (BOOL)_shouldShowCameraPage {
    return NO;
}

%end

// Policy / Capability Provider for Lock Screen Camera & Today View
%hook SBDashBoardPolicyBasedBehaviorProvider

// Disables Lock Screen Camera swipe
- (BOOL)_canShowCamera {
    return NO;
}

// Disables Lock Screen Today View swipe
- (BOOL)_canShowTodayView {
    return NO;
}

// Filters out Camera and Today View capabilities from CoverSheet restricted capabilities
- (unsigned long long)restrictedCapabilities {
    return %orig | (1ULL << 2) | (1ULL << 6);
}

%end

// Prevent CoverSheet from registering Today View or Camera pages in the horizontal scroll view
%hook SBDashBoardViewController

- (BOOL)_isTodayViewEnabled {
    return NO;
}

- (BOOL)isTodayViewEnabled {
    return NO;
}

- (BOOL)_shouldShowTodayView {
    return NO;
}

- (BOOL)_isCameraPageEnabled {
    return NO;
}

%end

// Ensure Lock Screen Camera & Today View policies report disabled
%hook SBMainDisplayPolicyAggregator

- (BOOL)_allowsCapabilityLockScreenCameraWithExplanation:(id *)arg1 {
    if (arg1) *arg1 = nil;
    return NO;
}

- (BOOL)_allowsCapabilityLockScreenTodayViewWithExplanation:(id *)arg1 {
    if (arg1) *arg1 = nil;
    return NO;
}

%end

%end // group SpringBoardLockScreenPageSwipes

%group SpringBoardLockScreenPosterSwitcher

// ----------------------------------------------------------------------------
// 3. Disable iOS 16+ Lock Screen Touch-and-Hold Wallpaper/Poster Switcher
// ----------------------------------------------------------------------------
%hook CSCoverSheetViewController

- (void)_setupPosterSwitcherGestureRecognizer {
    // Prevent CoverSheet from installing the long-press wallpaper switcher recognizer
}

- (void)_handlePosterSwitcherActivation:(id)sender {
    // Prevent Lock Screen wallpaper switcher / customization gallery activation
}

%end

%end // group SpringBoardLockScreenPosterSwitcher

%group SpringBoardLockScreenCameraPrewarm

// Prevent Lock Screen Camera Prewarm on edge touch/swipe so battery isn't used
%hook SBCameraPrewarmManager

- (void)prewarmCameraForIdentifier:(id)arg1 {
    // Do not prewarm camera from Lock Screen swipe
}

- (void)prewarmCameraForIdentifier:(id)arg1 prewarmReason:(id)arg2 {
    // Do not prewarm camera from Lock Screen swipe
}

%end

%end // group SpringBoardLockScreenCameraPrewarm

%ctor {
    @autoreleasepool {
        NSString *bundleID = [[NSBundle mainBundle] bundleIdentifier];
        if (![bundleID isEqualToString:@"com.apple.springboard"]) return;

        iikHideFlashlight = iiKitPrefEnabledWithFallback(iiKitPrefLockScreenFlashlight, iiKitPrefLockScreenQuickActions);
        iikHideCamera = iiKitPrefEnabledWithFallback(iiKitPrefLockScreenCamera, iiKitPrefLockScreenQuickActions);
        if (iikHideFlashlight || iikHideCamera) {
            %init(SpringBoardLockScreenQuickActions);
        }
        if (iiKitPrefEnabled(iiKitPrefLockScreenPageSwipes)) {
            %init(SpringBoardLockScreenPageSwipes);
        }
        if (iiKitPrefEnabled(iiKitPrefLockScreenPosterSwitcher)) {
            %init(SpringBoardLockScreenPosterSwitcher);
        }
        if (iiKitPrefEnabled(iiKitPrefLockScreenCameraPrewarm)) {
            %init(SpringBoardLockScreenCameraPrewarm);
        }
    }
}
