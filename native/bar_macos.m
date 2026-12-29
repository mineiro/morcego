// The bat in the menu bar: a status item that says when it is clicked, and where its panel goes.
#import <AppKit/AppKit.h>
#include <stdint.h>

#include "about_macos.h"
#include "login_macos.h"

// One colour, so macOS can paint it to suit the menu bar. Ears up and eyes open, or lowered and shut.
static const char *const AWAKE = "<svg xmlns='http://www.w3.org/2000/svg' width='20' height='20' viewBox='0 0 22 22'><path fill-rule='evenodd' d='M2.3 1.8C6 2.5 8.5 4.5 9.2 7.3Q11 6.9 12.8 7.3C13.5 4.5 16 2.5 19.7 1.8 20.7 5.8 20 9.2 18 11.8 17.9 16.2 15 19 11 19S4.1 16.2 4 11.8C2 9.2 1.3 5.8 2.3 1.8zM9.7 12.4a1.45 1.45 0 1 1-2.9 0a1.45 1.45 0 1 1 2.9 0zM15.2 12.4a1.45 1.45 0 1 1-2.9 0a1.45 1.45 0 1 1 2.9 0z'/></svg>";
static const char *const ASLEEP = "<svg xmlns='http://www.w3.org/2000/svg' width='20' height='20' viewBox='0 0 22 22'><path fill-rule='evenodd' d='M.7 3.9C4.3 3.6 7.5 4.9 8.9 7.4Q11 6.9 13.1 7.4C14.5 4.9 17.7 3.6 21.3 3.9 21.4 7.6 20.2 10.7 18 12.3 17.7 16.5 15 19 11 19S4.3 16.5 4 12.3C1.8 10.7.6 7.6.7 3.9zM5.9 13.2Q8 15.2 10.1 13.2L9.3 12.2Q8 13.4 6.7 12.2zM11.9 13.2Q14 15.2 16.1 13.2L15.3 12.2Q14 13.4 12.7 12.2z'/></svg>";

// What was asked for since the last look. The same numbers as in bar.blood.
enum { NOTHING = 0, TOGGLE = 1, WINDOW = 2, QUIT = 3, REMOVE = 4, SPEAK = 5, SLEEP = 6, SETTINGS = 7, PIN = 8, SHOW = 9 };

@interface MorcegoBar : NSObject
@property(strong) NSStatusItem *item;
@property(strong) NSImage *awake;
@property(strong) NSImage *asleep;
@property int32_t asked;
@property BOOL pinned;
@property BOOL playing;
@property BOOL showWanted;
@end

@implementation MorcegoBar
- (void)click:(id)sender {
    NSEvent *e = NSApp.currentEvent;
    if (e.type != NSEventTypeRightMouseDown && !(e.modifierFlags & NSEventModifierFlagControl)) {
        self.asked = TOGGLE;
        return;
    }
    NSMenu *menu = [[NSMenu alloc] init];
    [menu addItemWithTitle:@"About Morcego" action:@selector(about:) keyEquivalent:@""].target = self;
    [menu addItem:NSMenuItem.separatorItem];
    [menu addItemWithTitle:@"Open Window" action:@selector(window:) keyEquivalent:@""].target = self;
    NSMenuItem *pin = [menu addItemWithTitle:@"Pin Mini Player" action:@selector(pin:) keyEquivalent:@""];
    pin.target = self;
    pin.state = self.pinned ? NSControlStateValueOn : NSControlStateValueOff;
    if (self.playing)
        [menu addItemWithTitle:@"Sleep & Release Dongle" action:@selector(sleep:) keyEquivalent:@""].target = self;
    [menu addItemWithTitle:@"Speak Status" action:@selector(speak:) keyEquivalent:@""].target = self;
    [menu addItemWithTitle:@"Settings…" action:@selector(settings:) keyEquivalent:@","].target = self;
    [menu addItem:NSMenuItem.separatorItem];
    NSMenuItem *login = morcego_login_item(self, @selector(login:));
    if (login) {
        morcego_login_mark(login);
        [menu addItem:login];
    }
    [menu addItemWithTitle:@"Remove from Menu Bar" action:@selector(remove:) keyEquivalent:@""].target = self;
    [menu addItem:NSMenuItem.separatorItem];
    [menu addItemWithTitle:@"Quit Morcego" action:@selector(quit:) keyEquivalent:@"q"].target = self;
    NSStatusBarButton *button = self.item.button;
    [menu popUpMenuPositioningItem:nil atLocation:NSMakePoint(0, NSMinY(button.bounds)) inView:button];
}
- (void)pin:(id)sender { self.asked = PIN; }
- (void)sleep:(id)sender { self.asked = SLEEP; }
- (void)speak:(id)sender { self.asked = SPEAK; }
- (void)settings:(id)sender { self.asked = SETTINGS; }
- (void)about:(id)sender { morcego_about(); }
- (void)window:(id)sender { self.asked = WINDOW; }
- (void)login:(id)sender { morcego_login_flip(); }
- (void)remove:(id)sender { self.asked = REMOVE; }
- (void)quit:(id)sender { self.asked = QUIT; }
- (void)showMini:(NSNotification *)note {
    @synchronized(self) { self.showWanted = YES; }
}
@end

static MorcegoBar *bar;
static MorcegoBar *watcher;

// Registers before the bar lock is taken, so a request arriving during launch is kept.
void morcego_bar_watch(void) {
    @autoreleasepool {
        if (watcher) return;
        watcher = [[MorcegoBar alloc] init];
        [NSDistributedNotificationCenter.defaultCenter addObserver:watcher selector:@selector(showMini:)
            name:@"app.morcego.showMini" object:nil];
    }
}

// Asks the running panel to show, without toggling it off if it is already open.
void morcego_bar_summon(void) {
    @autoreleasepool {
        [NSDistributedNotificationCenter.defaultCenter postNotificationName:@"app.morcego.showMini"
            object:nil userInfo:nil deliverImmediately:YES];
    }
}

static NSImage *drawn(const char *svg) {
    NSImage *image = [[NSImage alloc] initWithData:[NSData dataWithBytes:svg length:strlen(svg)]];
    image.template = YES;
    return image;
}

// Puts the bat in the menu bar. Returns 0 if it can't.
int32_t morcego_bar_open(void) {
    @autoreleasepool {
        if (bar) return 1;
        MorcegoBar *b = [[MorcegoBar alloc] init];
        b.awake = drawn(AWAKE);
        b.asleep = drawn(ASLEEP);
        b.item = [NSStatusBar.systemStatusBar statusItemWithLength:NSSquareStatusItemLength];
        if (!b.item.button || !b.awake || !b.asleep) return 0;
        b.item.autosaveName = @"Morcego";
        b.item.button.target = b;
        b.item.button.action = @selector(click:);
        [b.item.button sendActionOn:NSEventMaskLeftMouseDown | NSEventMaskRightMouseDown];
        bar = b;
        return 1;
    }
}

void morcego_bar_close(void) {
    @autoreleasepool {
        if (bar) [NSStatusBar.systemStatusBar removeStatusItem:bar.item];
        bar = nil;
    }
}

void morcego_bar_show(int32_t playing, int32_t open, int32_t pinned,
                      const uint8_t *title, uint64_t len, const uint8_t *label, uint64_t labelLen) {
    @autoreleasepool {
        bar.pinned = pinned != 0;
        bar.playing = playing != 0;
        morcego_icon_show(bar.playing);
        NSStatusBarButton *button = bar.item.button;
        NSString *text = len ? [[NSString alloc] initWithBytes:title length:len encoding:NSUTF8StringEncoding] : @"";
        bar.item.length = text.length ? NSVariableStatusItemLength : NSSquareStatusItemLength;
        button.imagePosition = text.length ? NSImageLeading : NSImageOnly;
        button.image = bar.playing ? bar.awake : bar.asleep;
        button.font = [NSFont monospacedDigitSystemFontOfSize:12 weight:NSFontWeightRegular];
        button.title = text;
        button.accessibilityLabel = [[NSString alloc] initWithBytes:label length:labelLen encoding:NSUTF8StringEncoding];
        button.toolTip = button.accessibilityLabel;
        button.accessibilityHelp = @"Click for the mini player. Control-click for settings and playback options.";
        [button highlight:open != 0];
    }
}

int32_t morcego_bar_asked(void) {
    @autoreleasepool {
        BOOL show = NO;
        if (watcher) {
            @synchronized(watcher) {
                show = watcher.showWanted;
                watcher.showWanted = NO;
            }
        }
        if (show) {
            bar.asked = NOTHING;
            return SHOW;
        }
        int32_t asked = bar.asked;
        bar.asked = NOTHING;
        return asked;
    }
}

// Whether the bat has reached its place.
int32_t morcego_bar_ready(void) {
    @autoreleasepool {
        NSWindow *home = bar.item.button.window;
        return home.screen && NSMaxY(home.frame) >= NSMaxY(home.screen.frame) - 1;
    }
}

// The bottom left corner for a panel under the bat, in screen points: x, or y if `up`.
double morcego_bar_corner(double w, double h, int32_t up) {
    @autoreleasepool {
        NSWindow *home = bar.item.button.window;
        if (!home) return 0;
        NSRect at = home.frame;
        if (up) return NSMinY(at) - 6 - h;
        NSRect room = (home.screen ?: NSScreen.mainScreen).visibleFrame;
        return fmax(NSMinX(room) + 8, fmin(NSMidX(at) - w / 2, NSMaxX(room) - w - 8));
    }
}
