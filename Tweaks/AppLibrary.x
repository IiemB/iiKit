#import <UIKit/UIKit.h>
#import "iiKitPrefs.h"

// ============================================================================
// AppLibrary.x — iiKit
// 1. Disable App Library Swipe: over-scrolling past the last Home Screen page
//    no longer brings up the App Library.
// 2. App Library Dock Icon: tapping the bundled "App Library" placeholder app
//    (applibrary/, com.iiemb.iikit.applibrary) opens the App Library instead
//    of launching the app, like an app drawer button. When this switch is off,
//    the placeholder app is hidden from the Home Screen and App Library.
//
// On iPhone (iOS 15+) the App Library is an overlay that SpringBoard presents
// when the user over-scrolls the last icon page; it is not a scroll page.
// Method names checked against iOS 16.1.2 SpringBoard / SpringBoardHome.
// ============================================================================

#define IIKAppLibraryBundleID @"com.iiemb.iikit.applibrary"

@interface SBIcon : NSObject
- (NSString *)applicationBundleID;
@end

@interface SBIconView : UIView
@property (nonatomic, retain) SBIcon *icon;
- (BOOL)isEditing;
@end

@interface SBHIconManager : NSObject
- (BOOL)isEditing;
@end

@interface SBIconController : UIViewController
+ (instancetype)sharedInstance;
@property (nonatomic, readonly) SBHIconManager *iconManager;
- (BOOL)isMainDisplayLibraryViewVisible;
- (void)presentLibraryFromOverlayControllerAnimated:(BOOL)animated completion:(id)completion;
@end

@interface SBApplicationInfo : NSObject
- (NSString *)bundleIdentifier;
@end

static BOOL iikIsPlaceholderIcon(SBIcon *icon) {
    if (![icon respondsToSelector:@selector(applicationBundleID)]) return NO;
    return [[icon applicationBundleID] isEqualToString:IIKAppLibraryBundleID];
}

// ----------------------------------------------------------------------------
// 1. Disable App Library Swipe
// ----------------------------------------------------------------------------
%group SpringBoardAppLibrarySwipe

%hook SBRootFolderView

// Treat the last page as a plain edge: no over-scroll, so no App Library.
- (BOOL)_shouldIgnoreOverscrollOnLastPageForOrientation:(long long)orientation {
    return YES;
}

%end

// Backup: drop the over-scroll events that drive the App Library overlay.
%hook SBIconController

- (void)iconManager:(id)manager rootFolderController:(id)controller didOverscrollOnLastPageByAmount:(double)amount {
}

- (void)iconManager:(id)manager rootFolderController:(id)controller didEndOverscrollOnLastPageWithVelocity:(double)velocity translation:(double)translation {
}

%end

%end // group SpringBoardAppLibrarySwipe

// ----------------------------------------------------------------------------
// 2a. App Library Dock Icon: tapping the placeholder app opens the App Library
// ----------------------------------------------------------------------------
%group SpringBoardAppLibraryDockIcon

%hook SBIconView

- (void)_handleTap {
    if (!iikIsPlaceholderIcon(self.icon)) {
        %orig;
        return;
    }
    SBIconController *iconController = [%c(SBIconController) sharedInstance];
    SBHIconManager *manager = iconController.iconManager;
    if (([self respondsToSelector:@selector(isEditing)] && [self isEditing]) ||
        ([manager respondsToSelector:@selector(isEditing)] && [manager isEditing])) {
        %orig; // jiggle mode: keep normal behavior
        return;
    }
    if (![iconController respondsToSelector:@selector(presentLibraryFromOverlayControllerAnimated:completion:)]) {
        %orig;
        return;
    }
    if ([iconController respondsToSelector:@selector(isMainDisplayLibraryViewVisible)] &&
        [iconController isMainDisplayLibraryViewVisible]) {
        return;
    }
    [iconController presentLibraryFromOverlayControllerAnimated:YES completion:nil];
}

%end

%end // group SpringBoardAppLibraryDockIcon

// ----------------------------------------------------------------------------
// 2b. App Library Dock Icon off: hide the placeholder app everywhere
// ----------------------------------------------------------------------------
%group SpringBoardAppLibraryHidePlaceholder

%hook SBApplicationInfo

- (BOOL)hasHiddenTag {
    if ([[self bundleIdentifier] isEqualToString:IIKAppLibraryBundleID]) return YES;
    return %orig;
}

%end

%hook SBIconModel

- (BOOL)isIconVisible:(SBIcon *)icon {
    if (iikIsPlaceholderIcon(icon)) return NO;
    return %orig;
}

%end

%end // group SpringBoardAppLibraryHidePlaceholder

%ctor {
    @autoreleasepool {
        NSString *bundleID = [[NSBundle mainBundle] bundleIdentifier];
        if (![bundleID isEqualToString:@"com.apple.springboard"]) return;

        if (iiKitPrefEnabled(iiKitPrefAppLibrarySwipe)) {
            %init(SpringBoardAppLibrarySwipe);
        }
        if (iiKitPrefEnabled(iiKitPrefAppLibraryDockIcon)) {
            %init(SpringBoardAppLibraryDockIcon);
        } else {
            %init(SpringBoardAppLibraryHidePlaceholder);
        }
    }
}
