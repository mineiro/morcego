// What Morcego.app adds to its window: a pulsing light in the Dock, the menu bar switch, and its other half.
#import <AppKit/AppKit.h>
#include <math.h>
#include <stdint.h>

#include "about_macos.h"
#include "login_macos.h"

// The bat with his light down, and over it the bat with his light up, more or less of it.
@interface MorcegoTile : NSView
@property(strong) NSImage *dim;
@property(strong) NSImage *lit;
@property double light;
@end

@implementation MorcegoTile
- (void)drawRect:(NSRect)dirty {
    [self.dim drawInRect:self.bounds];
    [self.lit drawInRect:self.bounds fromRect:NSZeroRect operation:NSCompositingOperationSourceOver fraction:self.light];
}
@end

@interface MorcegoDock : NSObject
@property(strong) MorcegoTile *tile;
@property(strong) NSTimer *beat;
@property(strong) NSMenuItem *item;
@property(strong) NSMenuItem *login;
@property int32_t switched;
@end

@implementation MorcegoDock
- (void)about:(id)sender { morcego_about(); }
- (void)flip:(id)sender { self.switched = 1; }
- (void)login:(id)sender { morcego_login_flip(); }
- (BOOL)validateMenuItem:(NSMenuItem *)item {
    if (item == self.login) morcego_login_mark(item);
    return YES;
}
- (void)beat:(NSTimer *)timer {
    double turn = NSProcessInfo.processInfo.systemUptime / 2.6 * 2 * M_PI;
    self.tile.light = 0.675 + 0.325 * sin(turn);
    [NSApp.dockTile display];
}
@end

static MorcegoDock *dock;

static NSImage *art(NSString *name) {
    NSString *path = [NSBundle.mainBundle pathForResource:name ofType:@"png"];
    return path ? [[NSImage alloc] initWithContentsOfFile:path] : nil;
}

// Once the app has its menus.
void morcego_dock_open(void) {
    @autoreleasepool {
        if (dock) return;
        dock = [[MorcegoDock alloc] init];
        NSMenu *menu = NSApp.mainMenu.itemArray.firstObject.submenu;
        if (menu) {
            dock.item = [[NSMenuItem alloc] initWithTitle:@"Show in Menu Bar" action:@selector(flip:) keyEquivalent:@""];
            dock.item.target = dock;
            [menu insertItemWithTitle:@"About Morcego" action:@selector(about:) keyEquivalent:@"" atIndex:0].target = dock;
            [menu insertItem:NSMenuItem.separatorItem atIndex:1];
            [menu insertItem:dock.item atIndex:2];
            dock.login = morcego_login_item(dock, @selector(login:));
            if (dock.login) [menu insertItem:dock.login atIndex:3];
            [menu insertItem:NSMenuItem.separatorItem atIndex:dock.login ? 4 : 3];
        }
        // Only the app has these. The bare command line tool keeps the system's icon.
        MorcegoTile *tile = [[MorcegoTile alloc] initWithFrame:NSMakeRect(0, 0, NSApp.dockTile.size.width, NSApp.dockTile.size.height)];
        tile.dim = art(@"awake-dim");
        tile.lit = art(@"awake");
        if (tile.dim && tile.lit) dock.tile = tile;
    }
}

// Lights the Dock icon while listening. If still, the light stays up. Otherwise the app's own icon, asleep.
void morcego_dock_show(int32_t listening, int32_t still) {
    @autoreleasepool {
        if (!dock.tile) return;
        still = still || NSProcessInfo.processInfo.lowPowerModeEnabled;
        BOOL beating = listening && !still;
        if (beating == (dock.beat != nil) && (listening != 0) == (NSApp.dockTile.contentView != nil)) return;
        [dock.beat invalidate];
        dock.beat = nil;
        dock.tile.light = 1;
        NSApp.dockTile.contentView = listening ? dock.tile : nil;
        [NSApp.dockTile display];
        if (beating) dock.beat = [NSTimer scheduledTimerWithTimeInterval:1.0 / 15 target:dock selector:@selector(beat:) userInfo:nil repeats:YES];
    }
}

void morcego_dock_tick(int32_t on) {
    @autoreleasepool { dock.item.state = on ? NSControlStateValueOn : NSControlStateValueOff; }
}

// Whether the menu bar switch was used since the last look.
int32_t morcego_dock_switched(void) {
    int32_t switched = dock.switched;
    dock.switched = 0;
    return switched;
}

// The window and the menu bar are two processes of one app.
static NSArray<NSRunningApplication *> *others(void) {
    NSString *id = NSBundle.mainBundle.bundleIdentifier;
    if (!id) return @[];
    pid_t me = getpid();
    return [[NSRunningApplication runningApplicationsWithBundleIdentifier:id]
        filteredArrayUsingPredicate:[NSPredicate predicateWithBlock:^BOOL(NSRunningApplication *a, NSDictionary *_) { return a.processIdentifier != me && !a.terminated; }]];
}

// Quits the rest of the app.
void morcego_dock_quit_others(void) {
    @autoreleasepool { for (NSRunningApplication *a in others()) [a terminate]; }
}

// Brings the window forward, if there is one. Returns 0 if not.
int32_t morcego_dock_front(void) {
    @autoreleasepool {
        for (NSRunningApplication *a in others()) {
            if (a.activationPolicy != NSApplicationActivationPolicyRegular) continue;
            [NSApp yieldActivationToApplication:a];
            [a activateWithOptions:NSApplicationActivateAllWindows];
            return 1;
        }
        return 0;
    }
}
