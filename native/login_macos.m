// Opening Morcego at login. The Mac keeps the list, in System Settings, so this only asks.
#import <AppKit/AppKit.h>
#import <ServiceManagement/ServiceManagement.h>
#include <stdint.h>

#include "login_macos.h"

// The same numbers as in login.blood.
enum { NOTHING = 0, OFF = 1, ON = 2, WAITING = 3, NO_APP = 4, FAILED = 5 };

static NSString *const AGENT = @"app.morcego.login.plist";
static int32_t news;

int32_t morcego_login_state(void) {
    @autoreleasepool {
        NSURL *there = [NSBundle.mainBundle.bundleURL URLByAppendingPathComponent:[@"Contents/Library/LaunchAgents" stringByAppendingPathComponent:AGENT]];
        if (![there checkResourceIsReachableAndReturnError:nil]) return NO_APP;
        switch ([SMAppService agentServiceWithPlistName:AGENT].status) {
            case SMAppServiceStatusEnabled: return ON;
            case SMAppServiceStatusRequiresApproval: return WAITING;
            default: return OFF;
        }
    }
}

// Returns how it is afterwards.
int32_t morcego_login_set(int32_t on) {
    @autoreleasepool {
        int32_t was = morcego_login_state();
        if (was == NO_APP || was == (on ? ON : OFF)) return was;
        SMAppService *agent = [SMAppService agentServiceWithPlistName:AGENT];
        NSError *error;
        BOOL fine = on ? [agent registerAndReturnError:&error] : [agent unregisterAndReturnError:&error];
        int32_t now = morcego_login_state();
        // The user turned it off in System Settings before, and only the user can turn it on again there.
        if (on && now == WAITING) [SMAppService openSystemSettingsLoginItems];
        else if (!fine) {
            NSLog(@"Morcego: login: %@", error);
            return FAILED;
        }
        return now;
    }
}

void morcego_login_flip(void) {
    int32_t was = morcego_login_state();
    news = morcego_login_set(was != ON);
}

// What came of the menu item since the last look.
int32_t morcego_login_news(void) {
    int32_t what = news;
    news = NOTHING;
    return what;
}

NSMenuItem *morcego_login_item(id target, SEL action) {
    if (morcego_login_state() == NO_APP) return nil;
    NSMenuItem *item = [[NSMenuItem alloc] initWithTitle:@"Open at Login" action:action keyEquivalent:@""];
    item.target = target;
    return item;
}

void morcego_login_mark(NSMenuItem *item) {
    int32_t now = morcego_login_state();
    item.state = now == ON ? NSControlStateValueOn : now == WAITING ? NSControlStateValueMixed : NSControlStateValueOff;
}
