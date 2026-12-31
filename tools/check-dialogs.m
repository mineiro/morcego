// tools/check-icons.sh --dialogs. Exercise AppKit in the disposable test app.
#import "dialogs_macos.h"
#import "gestures_macos.h"
#import "window_log_macos.h"
#include <stdio.h>
#include <stdlib.h>

#define CHECK(c) do { if (!(c)) { fprintf(stderr, "dialog check failed at line %d: %s\n", __LINE__, #c); exit(1); } } while (0)
extern int32_t morcego_dock_cmd(void);
extern void morcego_dock_restore_frame(uint64_t host);
extern void morcego_dock_scope(int32_t, int32_t, int32_t);
extern void morcego_dock_sync(int32_t, int32_t, int32_t, int32_t, int32_t, int32_t, int32_t, int32_t, int32_t,
                              int32_t, int32_t, int32_t, int32_t, int32_t, int32_t, int32_t, int32_t, int32_t, int32_t);
extern void morcego_dock_bands(float, float, const uint8_t *, uint64_t);

static NSWindow *receiver;
void *blood_mac_nswindow(uint64_t host) { return host == 1 ? (__bridge void *)receiver : NULL; }

static int clicks;
uint64_t blood_ui_post_event(uint64_t host, uint64_t kind, uint64_t mods, int64_t a, int64_t b) {
    CHECK(host == 1 && kind == MorcegoContext && mods == 0 && a == 180 * 16 && b == 210 * 16);
    ++clicks;
    return 1;
}

static void checkContext(BOOL choose) {
    NSRect before = receiver.frame;
    NSCursor *original = NSCursor.currentCursor;
    morcego_grabbing(1, 1);
    CHECK(NSCursor.currentCursor == NSCursor.closedHandCursor);
    morcego_grabbing(1, 0);
    CHECK(NSCursor.currentCursor == original);
    NSEvent *click = [NSEvent mouseEventWithType:NSEventTypeRightMouseDown
        location:NSMakePoint(180, receiver.contentView.bounds.size.height - 210)
        modifierFlags:0 timestamp:NSProcessInfo.processInfo.systemUptime
        windowNumber:receiver.windowNumber context:nil eventNumber:1 clickCount:1 pressure:1];
    clicks = 0;
    [NSApp sendEvent:click];
    CHECK(clicks == 1);
    __block BOOL tracked = NO;
    NSNotificationCenter *center = NSNotificationCenter.defaultCenter;
    id observer = [center addObserverForName:NSMenuDidBeginTrackingNotification object:nil queue:nil
                                 usingBlock:^(NSNotification *note) {
        NSMenu *menu = note.object;
        if (![menu.title isEqual:@"Morcego"]) return;
        tracked = YES;
        CHECK(menu.numberOfItems == 3 && [menu itemAtIndex:1].separatorItem);
        CHECK([[menu itemAtIndex:2].title isEqual:@"Zoom In"] && [menu itemAtIndex:2].enabled);
        [NSRunLoop.mainRunLoop performInModes:@[NSEventTrackingRunLoopMode] block:^{
            if (choose) [menu performActionForItemAtIndex:2];
            [menu cancelTracking];
        }];
    }];
    const char *items = "Tune to 88.9 MHz\n\nZoom In";
    int32_t result = morcego_context(1, 180, 210, (const uint8_t *)items, strlen(items));
    [center removeObserver:observer];
    CHECK(tracked && result == (choose ? 3 : 0));
    CHECK(NSEqualRects(before, receiver.frame) && receiver.keyWindow);
}

static void pump(int line, BOOL (^ready)(void)) {
    NSDate *limit = [NSDate dateWithTimeIntervalSinceNow:3];
    while (!ready()) {
        if (limit.timeIntervalSinceNow <= 0) {
            NSLog(@"Timed out at line %d: active %d, key %@, main %@, receiver %@ (visible %d, key %d), sheet %@, ordered %@",
                  line, NSApp.active, NSApp.keyWindow, NSApp.mainWindow, receiver, receiver.visible, receiver.keyWindow,
                  receiver.attachedSheet, NSApp.orderedWindows);
            exit(1);
        }
        NSEvent *event = [NSApp nextEventMatchingMask:NSEventMaskAny
            untilDate:[NSDate dateWithTimeIntervalSinceNow:0.02] inMode:NSDefaultRunLoopMode dequeue:YES];
        if (event) [NSApp sendEvent:event];
        [NSApp updateWindows];
    }
}
#define eventsUntil(ready) pump(__LINE__, ready)

static NSEvent *key(NSWindow *window, NSString *text, unsigned short code, NSEventModifierFlags modifiers) {
    return [NSEvent keyEventWithType:NSEventTypeKeyDown location:NSZeroPoint modifierFlags:modifiers
        timestamp:NSProcessInfo.processInfo.systemUptime windowNumber:window.windowNumber context:nil
        characters:text charactersIgnoringModifiers:text isARepeat:NO keyCode:code];
}

static NSView *find(NSView *view, NSString *label) {
    if ([view.accessibilityLabel isEqual:label] ||
        ([view isKindOfClass:NSButton.class] && [((NSButton *)view).title isEqual:label])) return view;
    for (NSView *child in view.subviews) {
        NSView *match = find(child, label);
        if (match) return match;
    }
    return nil;
}

static void closeKey(NSWindow *window) {
    CHECK([NSApp.mainMenu performKeyEquivalent:key(window, @"w", 13, NSEventModifierFlagCommand)]);
    CHECK(!morcego_dock_cmd());
}

static void checkReceiverFrame(void) {
    NSRect before = receiver.frame;
    NSRect visible = receiver.screen.visibleFrame;
    NSRect inset = NSIntegralRect(NSInsetRect(visible, 8, 8));
    [receiver setFrame:inset display:YES];
    NSRect saved = receiver.frame;
    [receiver saveFrameUsingName:@"Morcego Receiver"];
    [receiver setFrame:before display:YES];
    CHECK(!NSEqualRects(saved, receiver.frame));
    morcego_dock_restore_frame(1);
    CHECK(NSEqualRects(saved, receiver.frame));
    // Simulate an external tiler and a display notification. A band
    // shortcut should leave the latest dimensions in place.
    for (int gap = 1; gap <= 12; gap += 11) {
        [receiver setFrame:NSIntegralRect(NSInsetRect(visible, gap, gap)) display:YES];
        NSRect tiled = receiver.frame;
        [NSNotificationCenter.defaultCenter postNotificationName:NSWindowDidChangeScreenNotification object:receiver];
        CHECK([NSApp.mainMenu performKeyEquivalent:key(receiver, @"2", 19, NSEventModifierFlagCommand)]);
        CHECK(morcego_dock_cmd() == 51 && !morcego_dock_cmd());
        morcego_window_mode(1, NO);
        CHECK(NSEqualRects(tiled, receiver.frame) && receiver.keyWindow);
    }
    [receiver setFrame:before display:YES];
    puts("ok: native receiver frame restoration and band shortcuts after external resizing");
}

static void checkWindowLog(void) {
    NSString *dir = NSTemporaryDirectory();
    NSString *path = [dir stringByAppendingPathComponent:@"window.log"];
    NSFileManager *fs = NSFileManager.defaultManager;
    CHECK(![fs fileExistsAtPath:path]);
    morcego_window_log(1, (const uint8_t *)dir.UTF8String, strlen(dir.UTF8String));
    NSMenu *help = NSApp.helpMenu;
    NSMenuItem *toggle = [help itemWithTitle:@"Log Window Changes"];
    NSMenuItem *reveal = [help itemWithTitle:@"Reveal Window Log in Finder"];
    [help update];
    CHECK(toggle && toggle.enabled && !toggle.state && reveal && !reveal.enabled);
    NSRect before = receiver.frame;
    [receiver setContentSize:NSMakeSize(700, 500)];
    [receiver setFrame:before display:YES];
    CHECK(![fs fileExistsAtPath:path]);
    [help performActionForItemAtIndex:[help indexOfItem:toggle]];
    [help update];
    CHECK(toggle.state && reveal.enabled && NSEqualRects(before, receiver.frame));
    CHECK([NSApp.mainMenu performKeyEquivalent:key(receiver, @"2", 19, NSEventModifierFlagCommand)]);
    CHECK(morcego_dock_cmd() == 51 && !morcego_dock_cmd());
    CHECK(NSEqualRects(before, receiver.frame));
    morcego_window_mode(1, NO);
    [NSNotificationCenter.defaultCenter postNotificationName:NSApplicationDidChangeScreenParametersNotification object:NSApp];
    [receiver setContentSize:NSMakeSize(700, 500)];
    [receiver setFrame:before display:YES];
    [help performActionForItemAtIndex:[help indexOfItem:toggle]];
    [help update];
    CHECK(!toggle.state && reveal.enabled);
    NSString *text = [NSString stringWithContentsOfFile:path encoding:NSUTF8StringEncoding error:nil];
    CHECK([text containsString:@"start frame="] && [text containsString:@"band-command=2"] &&
          [text containsString:@"band=2"] && [text containsString:@"NSWindowDidResizeNotification"] &&
          [text containsString:NSApplicationDidChangeScreenParametersNotification] &&
          [text containsString:@"content="] && [text containsString:@"700"] && [text containsString:@"stop frame="]);
    CHECK(([fs attributesOfItemAtPath:path error:nil].filePosixPermissions & 0077) == 0);
    [receiver setContentSize:NSMakeSize(750, 525)];
    [receiver setFrame:before display:YES];
    CHECK([text isEqual:[NSString stringWithContentsOfFile:path encoding:NSUTF8StringEncoding error:nil]]);
    CHECK([fs removeItemAtPath:path error:nil]);
    puts("ok: window logging off by default, private, band command, resize and stop");
}

static void checkBands(BOOL choose) {
    NSRect before = receiver.frame;
    NSString *frequencies = @"98 MHz\n121.5 MHz\n146.52 MHz\n156.8 MHz\n433.5 MHz\n462.5625 MHz\n446.00625 MHz";
    __block BOOL tracked = NO;
    NSNotificationCenter *center = NSNotificationCenter.defaultCenter;
    id observer = [center addObserverForName:NSMenuDidBeginTrackingNotification object:nil queue:nil
                                 usingBlock:^(NSNotification *note) {
        NSMenu *popup = note.object;
        if (![popup.title isEqual:@"Band"]) return;
        tracked = YES;
        CHECK(popup != [NSApp.mainMenu itemWithTitle:@"Band"].submenu && popup.numberOfItems == 7);
        CHECK([[popup itemAtIndex:1].subtitle isEqual:@"121.5 MHz"]);
        CHECK([[popup itemAtIndex:5].title isEqual:@"Walkies"]);
        CHECK([[popup itemAtIndex:6].subtitle isEqual:@"446.00625 MHz"]);
        [NSRunLoop.mainRunLoop performInModes:@[NSEventTrackingRunLoopMode] block:^{
            if (choose) [popup performActionForItemAtIndex:1];
            [popup cancelTracking];
        }];
    }];
    morcego_dock_bands(150, 40, (const uint8_t *)frequencies.UTF8String, strlen(frequencies.UTF8String));
    [center removeObserver:observer];
    CHECK(tracked && morcego_dock_cmd() == (choose ? 51 : 0) && !morcego_dock_cmd());
    CHECK(receiver.keyWindow && NSEqualRects(before, receiver.frame));
}

static void checkPinnedHunt(void) {
    NSMenu *radio = [NSApp.mainMenu itemWithTitle:@"Radio"].submenu;
    NSMenuItem *hunt = [radio itemWithTitle:@"Hunt Pinned Channels"];
    NSEvent *shortcut = key(receiver, @"F", 3, NSEventModifierFlagCommand | NSEventModifierFlagShift);
    NSRect before = receiver.frame;
    for (int enabled = 0; enabled <= 1; ++enabled) {
        morcego_dock_sync(1, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, enabled);
        [radio update];
        CHECK(hunt && hunt.enabled == enabled);
        BOOL handled = [NSApp.mainMenu performKeyEquivalent:shortcut];
        CHECK(!enabled || handled);
        CHECK(morcego_dock_cmd() == (enabled ? 46 : 0) && !morcego_dock_cmd());
    }
    morcego_dock_scope(0, 0, 0);
    [radio update];
    [NSApp.mainMenu performKeyEquivalent:shortcut];
    CHECK(!hunt.enabled && !morcego_dock_cmd());
    CHECK(NSEqualRects(before, receiver.frame) && receiver.keyWindow);
    morcego_dock_scope(1, 1, 1);
}

static void checkSettings(int theme) {
    morcego_settings_sync(1, theme, 1, 0, 1, 0, 75, 1);
    eventsUntil(^BOOL { return [NSApp.keyWindow.title isEqual:@"Settings"]; });
    NSWindow *panel = NSApp.keyWindow;
    CHECK(!receiver.attachedSheet && panel.frame.size.width <= 640 && panel.frame.size.height <= 480);
    NSView *content = panel.contentView;
    [content layoutSubtreeIfNeeded];
    NSSegmentedControl *air = (id)find(content, @"Airband spacing");
    NSSegmentedControl *fm = (id)find(content, @"FM de-emphasis");
    NSSegmentedControl *appearance = (id)find(content, @"Appearance");
    NSSegmentedControl *access = (id)find(content, @"Agent access");
    CHECK(air && fm && appearance && access);
    CHECK(air.selectedSegment == 0 && fm.selectedSegment == 1 && access.selectedSegment == 1);
    CHECK(appearance.selectedSegment == (theme == 1 ? 2 : 1));
    for (NSControl *control in @[air, fm, appearance, access]) {
        CHECK(NSContainsRect(content.bounds, [control convertRect:control.bounds toView:content]));
    }
    for (int i = 0; i < 2; ++i) {
        air.selectedSegment = 1;
        [air sendAction:air.action to:air.target];
        CHECK(!strcmp(morcego_settings_choice(), "air833"));
    }
    NSButton *tap = (id)find(content, @"Use trackpad haptics");
    CHECK(tap && !tap.state);
    [tap performClick:nil];
    CHECK(!strcmp(morcego_settings_choice(), "tapOn"));
    NSButton *keys = (id)find(content, @"Enable single-key shortcuts");
    NSButton *frequency = (id)find(content, @"Show frequency in menu bar");
    CHECK(keys && keys.state && frequency && frequency.state);
    [keys performClick:nil];
    [frequency performClick:nil];
    CHECK(!strcmp(morcego_settings_choice(), "keysOff"));
    CHECK(!strcmp(morcego_settings_choice(), "titleOff"));
    for (NSSegmentedControl *control in @[appearance, fm, access]) {
        control.selectedSegment = 0;
        [control sendAction:control.action to:control.target];
    }
    CHECK(!strcmp(morcego_settings_choice(), "system"));
    CHECK(!strcmp(morcego_settings_choice(), "fm50"));
    CHECK(!strcmp(morcego_settings_choice(), "observe"));
    morcego_settings_sync(1, theme, 0, 1, 0, 1, 50, 0);
    CHECK(NSApp.keyWindow == panel && fm.selectedSegment == 0 && access.selectedSegment == 0);
    CHECK(!*morcego_settings_choice());
    if (theme == 1) closeKey(panel);
    else [NSApp sendEvent:key(panel, @"\e", 53, 0)];
    eventsUntil(^BOOL { return !panel.visible && receiver.keyWindow; });
}

static void checkSheet(int theme, int action) {
    CHECK(!morcego_recording_sheet(1, 1, 1, 1, theme));
    eventsUntil(^BOOL { return receiver.attachedSheet && receiver.attachedSheet.keyWindow; });
    NSWindow *sheet = receiver.attachedSheet;
    CHECK(!morcego_context(1, 180, 210, (const uint8_t *)"Zoom In", 7));
    NSMenu *app = NSApp.mainMenu.itemArray.firstObject.submenu;
    [app update];
    CHECK([app itemWithTitle:@"Settings…"] && ![app itemWithTitle:@"Settings…"].enabled);
    [NSApp.helpMenu update];
    CHECK(![NSApp.helpMenu itemWithTitle:@"Log Window Changes"].enabled);
    NSButton *keep = (id)find(sheet.contentView, @"Keep Recording");
    NSButton *save = (id)find(sheet.contentView, @"Save and Open Sky");
    CHECK(keep && save && [keep.keyEquivalent isEqual:@"\e"] && [save.keyEquivalent isEqual:@"\r"]);
    CHECK(NSWidth(sheet.frame) <= NSWidth(receiver.frame) && NSHeight(sheet.frame) <= NSHeight(receiver.frame));
    CHECK(!morcego_recording_sheet(1, 1, 1, 1, theme) && receiver.attachedSheet == sheet);
    switch (action) {
        case 0: closeKey(sheet); break;
        case 1: [NSApp sendEvent:key(sheet, @"\e", 53, 0)]; break;
        case 2: [NSApp sendEvent:key(sheet, @"\r", 36, 0)]; break;
        case 3: [keep performClick:nil]; break;
        case 4: [save performClick:nil]; break;
        default: CHECK(!morcego_recording_sheet(1, 0, 0, 0, theme)); break;
    }
    eventsUntil(^BOOL { return !receiver.attachedSheet; });
    if (action < 5) {
        __block int reply = 0;
        eventsUntil(^BOOL { reply = morcego_recording_sheet(1, 1, 1, 1, theme); return reply != 0; });
        CHECK(reply == (action == 2 || action == 4 ? 2 : 1));
    }
    eventsUntil(^BOOL { return receiver.keyWindow; });
    [app update];
    CHECK([app itemWithTitle:@"Settings…"].enabled);
    CHECK(!morcego_dock_cmd() && receiver.visible);
}

void check_dialogs(void) {
    receiver = [[NSWindow alloc] initWithContentRect:NSMakeRect(0, 0, 640, 480)
        styleMask:NSWindowStyleMaskTitled | NSWindowStyleMaskClosable | NSWindowStyleMaskResizable |
                  NSWindowStyleMaskMiniaturizable | NSWindowStyleMaskFullSizeContentView
        backing:NSBackingStoreBuffered defer:NO];
    receiver.releasedWhenClosed = NO;
    receiver.contentMinSize = NSMakeSize(640, 480);
    receiver.titlebarAppearsTransparent = YES;
    receiver.titleVisibility = NSWindowTitleHidden;
    receiver.toolbarStyle = NSWindowToolbarStyleUnified;
    receiver.toolbar = [[NSToolbar alloc] initWithIdentifier:@"MorcegoTest"];
    [receiver setContentSize:NSMakeSize(640, 480)];
    [receiver center];
    [receiver makeKeyAndOrderFront:nil];
    [NSApp activateIgnoringOtherApps:YES];
    eventsUntil(^BOOL { return receiver.keyWindow && receiver.mainWindow; });
    checkReceiverFrame();
    checkWindowLog();
    morcego_gestures(1);
    for (int pass = 0; pass < 4; ++pass) {
        int theme = 1 + pass % 2;
        [receiver setContentSize:pass < 2 ? NSMakeSize(640, 480) : NSMakeSize(1180, 760)];
        checkSettings(theme);
        checkContext(theme == 1);
        checkBands(theme == 1);
        checkPinnedHunt();
        morcego_dock_scope(0, 0, 0);
        NSMenu *file = [NSApp.mainMenu itemWithTitle:@"File"].submenu;
        [file update];
        CHECK([file itemWithTitle:@"Close"].enabled && ![file itemWithTitle:@"Play Demo Air"].enabled);
        for (int action = 0; action < 6; ++action) checkSheet(theme, action);
        morcego_dock_scope(1, 1, 1);
        [file update];
        CHECK([file itemWithTitle:@"Play Demo Air"].enabled);
    }
    morcego_gestures(0);
    [receiver close];
    puts("ok: native secondary click, menu selection, dismissal, focus and sheet exclusion");
    puts("ok: native Settings, Band popup, pinned Hunt shortcut, recording sheet and focus at both sizes in light and dark");
}
