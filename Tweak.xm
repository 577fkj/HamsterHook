#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import <objc/runtime.h>
#include <stdint.h>

static NSString *const kHamsterProDefaultsKey = @"com.fuxiao.apps.Hamster.iap.proModel";

static Ivar HamsterFindIvar(Class cls, const char *name) {
    while (cls) {
        Ivar ivar = class_getInstanceVariable(cls, name);
        if (ivar) {
            return ivar;
        }
        cls = class_getSuperclass(cls);
    }
    return NULL;
}

static id HamsterGetObjectIvar(id obj, const char *name) {
    if (!obj) {
        return nil;
    }

    Ivar ivar = HamsterFindIvar(object_getClass(obj), name);
    if (!ivar) {
        return nil;
    }

    return object_getIvar(obj, ivar);
}

static BOOL HamsterSetBoolIvar(id obj, const char *name, BOOL value) {
    if (!obj) {
        return NO;
    }

    Ivar ivar = HamsterFindIvar(object_getClass(obj), name);
    if (!ivar) {
        return NO;
    }

    ptrdiff_t offset = ivar_getOffset(ivar);
    *(BOOL *)((uint8_t *)(__bridge void *)obj + offset) = value;
    return YES;
}

static void HamsterPersistUnlockedState(void) {
    NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
    [defaults setBool:YES forKey:kHamsterProDefaultsKey];
}

static void HamsterForceUnlockSettingsViewModel(id settingsViewModel) {
    static BOOL loggedUnlock = NO;

    if (!settingsViewModel) {
        return;
    }

    HamsterPersistUnlockedState();
    if (HamsterSetBoolIvar(settingsViewModel, "purchasedProModelProduct", YES) && !loggedUnlock) {
        loggedUnlock = YES;
        NSLog(@"[Hamster Hook] Forced purchasedProModelProduct=YES");
    }
}

static void HamsterForceUnlockFromSettingsController(id settingsViewController) {
    id settingsViewModel = HamsterGetObjectIvar(settingsViewController, "settingsViewModel");
    HamsterForceUnlockSettingsViewModel(settingsViewModel);
}

static void HamsterForceUnlockFromMainController(id mainViewController) {
    id settingsViewController = HamsterGetObjectIvar(mainViewController, "settingsViewController");
    HamsterForceUnlockFromSettingsController(settingsViewController);
}

static void HamsterForceUnlockFromApplication(void) {
    UIApplication *application = [UIApplication sharedApplication];
    UIWindow *window = application.keyWindow;

    if (!window) {
        for (UIWindow *candidate in application.windows) {
            if (candidate.isKeyWindow) {
                window = candidate;
                break;
            }
        }
    }

    if (!window) {
        window = application.windows.firstObject;
    }

    UIViewController *rootViewController = window.rootViewController;
    if (!rootViewController) {
        return;
    }

    HamsterForceUnlockFromMainController(rootViewController);
}

static void HamsterScheduleUnlockRefresh(void) {
    dispatch_async(dispatch_get_main_queue(), ^{
        HamsterForceUnlockFromApplication();
    });

    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.3 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        HamsterForceUnlockFromApplication();
    });

    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.0 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        HamsterForceUnlockFromApplication();
    });
}

%hook _TtC10HamsteriOS18MainViewController

- (void)viewDidLoad {
    %orig;
    HamsterForceUnlockFromMainController(self);
    HamsterScheduleUnlockRefresh();
}

- (void)viewDidAppear:(BOOL)animated {
    %orig(animated);
    HamsterForceUnlockFromMainController(self);
    HamsterScheduleUnlockRefresh();
}

%end

%hook _TtC10HamsteriOS22SettingsViewController

- (void)viewWillAppear:(BOOL)animated {
    HamsterForceUnlockFromSettingsController(self);
    %orig(animated);
    HamsterForceUnlockFromSettingsController(self);
}

%end

%ctor {
    @autoreleasepool {
        HamsterPersistUnlockedState();
        NSLog(@"[Hamster Hook] Tweak loaded");
    }
}
