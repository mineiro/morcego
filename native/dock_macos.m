// The receiver's Dock tile, document events and menus.
#import <AppKit/AppKit.h>
#import <Carbon/Carbon.h>
#include <stdint.h>

#include "about_macos.h"
#include "dialogs_macos.h"
#include "login_macos.h"
#include "window_log_macos.h"

extern void *blood_mac_nswindow(uint64_t host);

// AppKit restores the receiver once, taking the available screens into
// account. Leave later moves and resizes to the user and window manager.
void morcego_dock_restore_frame(uint64_t host) {
    @autoreleasepool {
        NSWindow *window = (__bridge NSWindow *)blood_mac_nswindow(host);
        [window setFrameAutosaveName:@"Morcego Receiver"];
    }
}

// The command IDs shared with dock.blood. Keep them in step.
enum {
    MorcegoCmdNone = 0,
    MorcegoCmdSettings = 1,

    MorcegoCmdOpenLibrary = 10,
    MorcegoCmdPlayDemo = 11,
    MorcegoCmdRecordWav = 12,
    MorcegoCmdRecordAll = 13,
    MorcegoCmdRevealRecordings = 14,
    MorcegoCmdCloseWindow = 15,

    MorcegoCmdUndo = 20,
    MorcegoCmdRenameStation = 21,
    MorcegoCmdCopyStation = 22,

    MorcegoCmdCommandJump = 30,
    MorcegoCmdToggleInspector = 31,
    MorcegoCmdToggleKnobs = 32,
    MorcegoCmdTogglePause = 33,
    MorcegoCmdZoomIn = 34,
    MorcegoCmdZoomOut = 35,
    MorcegoCmdActualSpan = 36,
    MorcegoCmdThemeSystem = 37,
    MorcegoCmdThemeDark = 38,
    MorcegoCmdThemeLight = 39,

    MorcegoCmdMute = 40,
    MorcegoCmdSleep = 41,
    MorcegoCmdFind = 42,
    MorcegoCmdKnot = 43,
    MorcegoCmdReplay = 44,
    MorcegoCmdEchoSweep = 45,
    MorcegoCmdHuntPinned = 46,

    MorcegoCmdBandFm = 50,
    MorcegoCmdBandAir = 51,
    MorcegoCmdBandHam = 52,
    MorcegoCmdBandSea = 53,
    MorcegoCmdBandHamHigh = 54,
    MorcegoCmdBandWalkie = 55,
    MorcegoCmdBandPmr = 56,

    MorcegoCmdWatchSky = 60,
    MorcegoCmdSetHome = 61,
    MorcegoCmdRefitAircraft = 62,

    MorcegoCmdKeyboardShortcuts = 70,
    MorcegoCmdToggleSidebar = 71,
};

enum { MorcegoCmdSlots = 64 };

@interface MorcegoDock : NSObject {
    int32_t _pending[MorcegoCmdSlots];
    uint32_t _head;
    uint32_t _tail;
    uint32_t _count;
}
@property(strong) NSMutableArray<NSString *> *documents;
@property(copy) NSString *lastDocument;
@property(strong) NSMenuItem *item;
@property(strong) NSMenuItem *login;
@property(strong) NSMutableDictionary<NSNumber *, NSMenuItem *> *byTag;
@property int32_t switched;
// What the main menu shows.
@property int32_t band;
@property int32_t theme;
@property BOOL sky;
@property BOOL muted;
@property BOOL asleep;
@property BOOL taping;
@property BOOL keeping;
@property BOOL paused;
@property BOOL inspector;
@property BOOL sidebar;
@property BOOL demo;
@property BOOL canUndo;
@property BOOL raw;
@property BOOL hunting;
@property BOOL canHuntPins;
@property BOOL scanning;
@property BOOL replaying;
@property BOOL restricted;
@property BOOL canJump;
@property BOOL canToggleSidebar;
@property BOOL controls;
@property BOOL pinned;
- (void)buildMainMenu;
- (void)applyState;
@end

@interface MorcegoDock ()
- (NSMenuItem *)putIn:(NSMenu *)menu title:(NSString *)title action:(SEL)action target:(id)target key:(NSString *)key mods:(NSEventModifierFlags)mods tag:(int32_t)tag;
- (NSMenuItem *)commandIn:(NSMenu *)menu title:(NSString *)title tag:(int32_t)tag key:(NSString *)key mods:(NSEventModifierFlags)mods;
- (NSMenuItem *)standardIn:(NSMenu *)menu title:(NSString *)title action:(SEL)action key:(NSString *)key mods:(NSEventModifierFlags)mods;
- (BOOL)commandEnabled:(int32_t)tag;
- (NSControlStateValue)checkedFor:(int32_t)tag;
@end

static void attachMenu(NSMenu *bar, NSString *title, NSMenu *submenu) {
    // Edit and Window belong to the shell's original bar. AppKit allows one parent.
    for (NSMenuItem *old in submenu.supermenu.itemArray) {
        if (old.submenu == submenu) { old.submenu = nil; break; }
    }
    NSMenuItem *top = [[NSMenuItem alloc] initWithTitle:title action:nil keyEquivalent:@""];
    top.submenu = submenu;
    [bar addItem:top];
}

@implementation MorcegoDock
- (instancetype)init {
    self = [super init];
    if (self) _byTag = [NSMutableDictionary dictionary];
    return self;
}

- (void)about:(id)sender { morcego_about(); }
- (void)flip:(id)sender { self.switched = 1; }
- (void)login:(id)sender { morcego_login_flip(); }
- (void)command:(NSMenuItem *)sender {
    if (sender.tag == MorcegoCmdCloseWindow && morcego_close_sheet()) return;
    if (sender.tag == MorcegoCmdCloseWindow && [NSApp.keyWindow isKindOfClass:NSPanel.class]) {
        [NSApp.keyWindow performClose:sender];
        return;
    }
    [self enqueue:(int32_t)sender.tag];
}
- (void)settingsRequested:(NSNotification *)note { [self enqueue:MorcegoCmdSettings]; }

// A small, lock-safe queue of menu choices for Blood to drain.
- (void)enqueue:(int32_t)cmd {
    if (cmd <= 0) return;
    if (cmd >= MorcegoCmdBandFm && cmd <= MorcegoCmdBandPmr) morcego_window_band(cmd - MorcegoCmdBandFm);
    @synchronized(self) {
        if (_count == MorcegoCmdSlots) {
            _head = (_head + 1u) % MorcegoCmdSlots;
            _count -= 1u;
        }
        _pending[_tail] = cmd;
        _tail = (_tail + 1u) % MorcegoCmdSlots;
        _count += 1u;
    }
}

- (int32_t)dequeue {
    @synchronized(self) {
        if (_count == 0u) return MorcegoCmdNone;
        int32_t cmd = _pending[_head];
        _head = (_head + 1u) % MorcegoCmdSlots;
        _count -= 1u;
        return cmd;
    }
}

- (NSMenuItem *)putIn:(NSMenu *)menu title:(NSString *)title action:(SEL)action target:(id)target key:(NSString *)key mods:(NSEventModifierFlags)mods tag:(int32_t)tag {
    NSMenuItem *it = [[NSMenuItem alloc] initWithTitle:title action:action keyEquivalent:key.length > 0 ? key : @""];
    if (key.length > 0) it.keyEquivalentModifierMask = mods;
    it.target = target;
    it.tag = (NSInteger)tag;
    [menu addItem:it];
    if (action == @selector(command:) && tag > 0) self.byTag[@(tag)] = it;
    return it;
}

- (NSMenuItem *)commandIn:(NSMenu *)menu title:(NSString *)title tag:(int32_t)tag key:(NSString *)key mods:(NSEventModifierFlags)mods {
    return [self putIn:menu title:title action:@selector(command:) target:self key:key mods:mods tag:tag];
}

- (NSMenuItem *)standardIn:(NSMenu *)menu title:(NSString *)title action:(SEL)action key:(NSString *)key mods:(NSEventModifierFlags)mods {
    return [self putIn:menu title:title action:action target:nil key:key mods:mods tag:MorcegoCmdNone];
}

- (BOOL)commandEnabled:(int32_t)tag {
    if (tag == MorcegoCmdCloseWindow) return YES;
    if (tag == MorcegoCmdSettings) return !NSApp.keyWindow.sheetParent;
    if ([NSApp.keyWindow isKindOfClass:NSPanel.class]) return NO;
    if (self.restricted) {
        if (tag == MorcegoCmdCommandJump) return self.canJump;
        if (tag == MorcegoCmdToggleSidebar) return self.canToggleSidebar;
        return NO;
    }
    switch (tag) {
        case MorcegoCmdUndo:
            return self.canUndo;
        case MorcegoCmdRecordAll:
            return self.keeping || (!self.sky && !self.asleep && !self.raw && !self.scanning);
        case MorcegoCmdFind:
            return !self.sky && !self.asleep && !self.raw && (!self.scanning || self.hunting);
        case MorcegoCmdHuntPinned:
            return self.canHuntPins;
        case MorcegoCmdReplay:
            return !self.sky && !self.asleep && !self.scanning;
        case MorcegoCmdKnot:
            return !self.sky && !self.asleep;
        case MorcegoCmdRenameStation:
            return !self.sky && !self.asleep && !self.demo;
        case MorcegoCmdRecordWav:
        case MorcegoCmdTogglePause:
        case MorcegoCmdToggleKnobs:
        case MorcegoCmdEchoSweep:
            return !self.sky && !self.asleep;
        case MorcegoCmdCopyStation:
        case MorcegoCmdMute:
            return !self.sky;
        case MorcegoCmdSetHome:
        case MorcegoCmdRefitAircraft:
            return self.sky;
        default:
            return YES;
    }
}

- (NSControlStateValue)checkedFor:(int32_t)tag {
    if (tag >= MorcegoCmdThemeSystem && tag <= MorcegoCmdThemeLight)
        return self.theme == tag - MorcegoCmdThemeSystem ? NSControlStateValueOn : NSControlStateValueOff;
    if (tag >= MorcegoCmdBandFm && tag <= MorcegoCmdBandPmr)
        return self.band == tag - MorcegoCmdBandFm ? NSControlStateValueOn : NSControlStateValueOff;
    switch (tag) {
        case MorcegoCmdPlayDemo: return self.demo ? NSControlStateValueOn : NSControlStateValueOff;
        case MorcegoCmdRecordWav: return self.taping ? NSControlStateValueOn : NSControlStateValueOff;
        case MorcegoCmdRecordAll: return self.keeping ? NSControlStateValueOn : NSControlStateValueOff;
        case MorcegoCmdTogglePause: return self.paused ? NSControlStateValueOn : NSControlStateValueOff;
        case MorcegoCmdToggleInspector: return self.inspector ? NSControlStateValueOn : NSControlStateValueOff;
        case MorcegoCmdToggleSidebar: return self.sidebar ? NSControlStateValueOn : NSControlStateValueOff;
        case MorcegoCmdMute: return self.muted ? NSControlStateValueOn : NSControlStateValueOff;
        case MorcegoCmdSleep: return self.asleep ? NSControlStateValueOn : NSControlStateValueOff;
        case MorcegoCmdWatchSky: return self.sky ? NSControlStateValueOn : NSControlStateValueOff;
        default: return NSControlStateValueOff;
    }
}

- (void)applyState {
    self.byTag[@(MorcegoCmdPlayDemo)].title = self.demo ? @"Exit Demo Air" : @"Play Demo Air";
    self.byTag[@(MorcegoCmdRecordWav)].title = self.taping ? @"Save WAV" : @"Record WAV (from 8s ago)";
    self.byTag[@(MorcegoCmdRecordAll)].title = self.keeping ? @"Save All Air (SigMF)" : @"Record All Air (SigMF)";
    self.byTag[@(MorcegoCmdWatchSky)].title = self.sky ? @"Return to Radio" : @"Watch Sky 1090 MHz";
    self.byTag[@(MorcegoCmdToggleInspector)].title = self.inspector ? @"Hide Inspector" : @"Show Inspector";
    self.byTag[@(MorcegoCmdToggleKnobs)].title = self.controls ? @"Hide Receiver Controls" : @"Show Receiver Controls";
    self.byTag[@(MorcegoCmdKnot)].title = self.pinned ? @"Unpin Station" : @"Pin Station";
    self.byTag[@(MorcegoCmdToggleSidebar)].title = self.sidebar ? @"Hide Sidebar" : @"Show Sidebar";
    self.byTag[@(MorcegoCmdTogglePause)].title = self.paused ? @"Resume Waterfall" : @"Pause Waterfall";
    self.byTag[@(MorcegoCmdSleep)].title = self.asleep ? @"Wake Radio" : @"Sleep & Release Dongle";
    self.byTag[@(MorcegoCmdMute)].title = self.muted ? @"Unmute" : @"Mute";
    self.byTag[@(MorcegoCmdMute)].hidden = self.asleep;
    self.byTag[@(MorcegoCmdFind)].title = self.hunting ? @"Stop Hunting" : self.band == 0 ? @"Find Stations" : @"Hunt Voices";
    self.byTag[@(MorcegoCmdReplay)].title = self.replaying ? @"Return to Live" : @"Replay";
    for (NSNumber *key in self.byTag) {
        int32_t tag = (int32_t)key.intValue;
        NSMenuItem *it = self.byTag[key];
        it.state = [self checkedFor:tag];
        it.enabled = [self commandEnabled:tag];
    }
}

- (void)buildMainMenu {
    [self.byTag removeAllObjects];
    // ui.Window's shell keeps static pointers to its Edit menu (so Blood text fields keep
    // Cmd+Z/X/C/V/A) and to the Close item in its Window menu. Keep those objects.
    NSMenu *oldBar = NSApp.mainMenu;
    NSMenu *editMenu = nil;
    NSMenu *windowMenu = NSApp.windowsMenu;
    for (NSMenuItem *top in oldBar.itemArray) {
        NSMenu *sub = top.submenu;
        if (!sub) continue;
        if (!editMenu && [sub.title isEqualToString:@"Edit"]) editMenu = sub;
        if (!windowMenu && [sub.title isEqualToString:@"Window"]) windowMenu = sub;
    }
    if (!editMenu) editMenu = [[NSMenu alloc] initWithTitle:@"Edit"];
    [editMenu removeAllItems];
    editMenu.title = @"Edit";
    if (!windowMenu) windowMenu = [[NSMenu alloc] initWithTitle:@"Window"];
    windowMenu.title = @"Window";
    // File > Close Window owns Cmd+W now; keep the Window menu standard.
    for (NSMenuItem *it in windowMenu.itemArray.copy) {
        if (it.action == @selector(performClose:)) [windowMenu removeItem:it];
    }
    if (windowMenu.numberOfItems == 0) {
        [self standardIn:windowMenu title:@"Minimize" action:@selector(performMiniaturize:) key:@"m" mods:NSEventModifierFlagCommand];
        [self standardIn:windowMenu title:@"Zoom" action:@selector(performZoom:) key:@"" mods:0];
    }
    if (![windowMenu itemWithTitle:@"Bring All to Front"]) {
        [windowMenu addItem:NSMenuItem.separatorItem];
        [self standardIn:windowMenu title:@"Bring All to Front" action:@selector(arrangeInFront:) key:@"" mods:0];
    }

    // Morcego
    NSMenu *appMenu = [[NSMenu alloc] initWithTitle:@"Morcego"];
    [self putIn:appMenu title:@"About Morcego" action:@selector(about:) target:self key:@"" mods:0 tag:MorcegoCmdNone];
    NSMenu *icons = morcego_icon_menu();
    if (icons) attachMenu(appMenu, icons.title, icons);
    [appMenu addItem:NSMenuItem.separatorItem];
    [self commandIn:appMenu title:@"Settings\u2026" tag:MorcegoCmdSettings key:@"," mods:NSEventModifierFlagCommand];
    [appMenu addItem:NSMenuItem.separatorItem];
    self.item = [self putIn:appMenu title:@"Show in Menu Bar" action:@selector(flip:) target:self key:@"" mods:0 tag:MorcegoCmdNone];
    self.login = morcego_login_item(self, @selector(login:));
    if (self.login) {
        [appMenu addItem:self.login];
        morcego_login_mark(self.login);
    }
    [appMenu addItem:NSMenuItem.separatorItem];
    [self standardIn:appMenu title:@"Hide Morcego" action:@selector(hide:) key:@"h" mods:NSEventModifierFlagCommand];
    [self standardIn:appMenu title:@"Hide Others" action:@selector(hideOtherApplications:) key:@"h" mods:NSEventModifierFlagCommand | NSEventModifierFlagOption];
    [self standardIn:appMenu title:@"Show All" action:@selector(unhideAllApplications:) key:@"" mods:0];
    [appMenu addItem:NSMenuItem.separatorItem];
    NSMenuItem *quit = [self standardIn:appMenu title:@"Quit Morcego" action:@selector(terminate:) key:@"q" mods:NSEventModifierFlagCommand];
    SEL quitSel = NSSelectorFromString(@"cmdQuit:");
    id delegate = NSApp.delegate;
    if (delegate && [delegate respondsToSelector:quitSel]) {
        quit.action = quitSel;
        quit.target = delegate;
    }

    // File
    NSMenu *fileMenu = [[NSMenu alloc] initWithTitle:@"File"];
    [self commandIn:fileMenu title:@"Open Recording\u2026" tag:MorcegoCmdOpenLibrary key:@"o" mods:NSEventModifierFlagCommand];
    [fileMenu addItem:NSMenuItem.separatorItem];
    [self commandIn:fileMenu title:@"Play Demo Air" tag:MorcegoCmdPlayDemo key:@"" mods:0];
    [self commandIn:fileMenu title:@"Record WAV (from 8s ago)" tag:MorcegoCmdRecordWav key:@"" mods:0];
    [self commandIn:fileMenu title:@"Record All Air (SigMF)" tag:MorcegoCmdRecordAll key:@"" mods:0];
    [fileMenu addItem:NSMenuItem.separatorItem];
    [self commandIn:fileMenu title:@"Reveal Recordings in Finder" tag:MorcegoCmdRevealRecordings key:@"r" mods:NSEventModifierFlagCommand | NSEventModifierFlagShift];
    [fileMenu addItem:NSMenuItem.separatorItem];
    [self commandIn:fileMenu title:@"Close" tag:MorcegoCmdCloseWindow key:@"w" mods:NSEventModifierFlagCommand];

    // Edit (the same NSMenu object the ui shell skips for Blood field chords)
    [self commandIn:editMenu title:@"Undo" tag:MorcegoCmdUndo key:@"z" mods:NSEventModifierFlagCommand];
    [editMenu addItem:NSMenuItem.separatorItem];
    [self commandIn:editMenu title:@"Rename Station\u2026" tag:MorcegoCmdRenameStation key:@"" mods:0];
    [self commandIn:editMenu title:@"Copy Frequency & Station" tag:MorcegoCmdCopyStation key:@"c" mods:NSEventModifierFlagCommand];
    [editMenu addItem:NSMenuItem.separatorItem];
    [self standardIn:editMenu title:@"Cut" action:@selector(cut:) key:@"x" mods:NSEventModifierFlagCommand];
    [self standardIn:editMenu title:@"Copy" action:@selector(copy:) key:@"" mods:0];
    [self standardIn:editMenu title:@"Paste" action:@selector(paste:) key:@"v" mods:NSEventModifierFlagCommand];
    [self standardIn:editMenu title:@"Select All" action:@selector(selectAll:) key:@"a" mods:NSEventModifierFlagCommand];

    // View
    NSMenu *viewMenu = [[NSMenu alloc] initWithTitle:@"View"];
    [self commandIn:viewMenu title:@"Search\u2026" tag:MorcegoCmdCommandJump key:@"k" mods:NSEventModifierFlagCommand];
    [viewMenu addItem:NSMenuItem.separatorItem];
    [self commandIn:viewMenu title:@"Show/Hide Sidebar" tag:MorcegoCmdToggleSidebar key:@"b" mods:NSEventModifierFlagCommand];
    [self commandIn:viewMenu title:@"Show/Hide Inspector" tag:MorcegoCmdToggleInspector key:@"i" mods:NSEventModifierFlagCommand | NSEventModifierFlagOption];
    [self commandIn:viewMenu title:@"Show Receiver Controls" tag:MorcegoCmdToggleKnobs key:@"" mods:0];
    [self commandIn:viewMenu title:@"Pause/Resume Waterfall" tag:MorcegoCmdTogglePause key:@"p" mods:NSEventModifierFlagCommand | NSEventModifierFlagOption];
    [viewMenu addItem:NSMenuItem.separatorItem];
    [self commandIn:viewMenu title:@"Zoom In" tag:MorcegoCmdZoomIn key:@"+" mods:NSEventModifierFlagCommand];
    [self commandIn:viewMenu title:@"Zoom Out" tag:MorcegoCmdZoomOut key:@"-" mods:NSEventModifierFlagCommand];
    [self commandIn:viewMenu title:@"Actual Span" tag:MorcegoCmdActualSpan key:@"0" mods:NSEventModifierFlagCommand];
    [viewMenu addItem:NSMenuItem.separatorItem];
    NSMenu *appearance = [[NSMenu alloc] initWithTitle:@"Appearance"];
    [self commandIn:appearance title:@"System" tag:MorcegoCmdThemeSystem key:@"" mods:0];
    [self commandIn:appearance title:@"Dark" tag:MorcegoCmdThemeDark key:@"" mods:0];
    [self commandIn:appearance title:@"Light" tag:MorcegoCmdThemeLight key:@"" mods:0];
    NSMenuItem *appearanceItem = [[NSMenuItem alloc] initWithTitle:@"Appearance" action:nil keyEquivalent:@""];
    appearanceItem.submenu = appearance;
    [viewMenu addItem:appearanceItem];
    [viewMenu addItem:NSMenuItem.separatorItem];
    [self standardIn:viewMenu title:@"Enter Full Screen" action:@selector(toggleFullScreen:) key:@"f" mods:NSEventModifierFlagCommand | NSEventModifierFlagControl];

    // Radio
    NSMenu *radioMenu = [[NSMenu alloc] initWithTitle:@"Radio"];
    // Let the focused Blood field consume spaces before the receiver's key bindings.
    [self commandIn:radioMenu title:@"Mute" tag:MorcegoCmdMute key:@"" mods:0];
    [self commandIn:radioMenu title:@"Sleep & Release Dongle" tag:MorcegoCmdSleep key:@"" mods:0];
    [radioMenu addItem:NSMenuItem.separatorItem];
    [self commandIn:radioMenu title:@"Find Stations / Hunt Voices" tag:MorcegoCmdFind key:@"" mods:0];
    [self commandIn:radioMenu title:@"Hunt Pinned Channels" tag:MorcegoCmdHuntPinned key:@"F" mods:NSEventModifierFlagCommand | NSEventModifierFlagShift];
    [self commandIn:radioMenu title:@"Pin Station" tag:MorcegoCmdKnot key:@"" mods:0];
    [self commandIn:radioMenu title:@"Replay / Return to Live" tag:MorcegoCmdReplay key:@"" mods:0];
    [self commandIn:radioMenu title:@"Echo Sweep" tag:MorcegoCmdEchoSweep key:@"e" mods:NSEventModifierFlagOption];

    // Band
    NSMenu *bandMenu = [[NSMenu alloc] initWithTitle:@"Band"];
    [self commandIn:bandMenu title:@"FM" tag:MorcegoCmdBandFm key:@"1" mods:NSEventModifierFlagCommand];
    [self commandIn:bandMenu title:@"Aircraft" tag:MorcegoCmdBandAir key:@"2" mods:NSEventModifierFlagCommand];
    [self commandIn:bandMenu title:@"Ham 2m" tag:MorcegoCmdBandHam key:@"3" mods:NSEventModifierFlagCommand];
    [self commandIn:bandMenu title:@"Marine" tag:MorcegoCmdBandSea key:@"4" mods:NSEventModifierFlagCommand];
    [self commandIn:bandMenu title:@"Ham UHF" tag:MorcegoCmdBandHamHigh key:@"5" mods:NSEventModifierFlagCommand];
    [self commandIn:bandMenu title:@"Walkies" tag:MorcegoCmdBandWalkie key:@"6" mods:NSEventModifierFlagCommand];
    [self commandIn:bandMenu title:@"PMR446" tag:MorcegoCmdBandPmr key:@"7" mods:NSEventModifierFlagCommand];

    // Sky
    NSMenu *skyMenu = [[NSMenu alloc] initWithTitle:@"Sky"];
    [self commandIn:skyMenu title:@"Watch Sky 1090 MHz" tag:MorcegoCmdWatchSky key:@"" mods:0];
    [skyMenu addItem:NSMenuItem.separatorItem];
    [self commandIn:skyMenu title:@"Set Antenna Home\u2026" tag:MorcegoCmdSetHome key:@"" mods:0];
    [self commandIn:skyMenu title:@"Refit All Aircraft" tag:MorcegoCmdRefitAircraft key:@"" mods:0];

    // Help
    NSMenu *helpMenu = [[NSMenu alloc] initWithTitle:@"Help"];
    [self commandIn:helpMenu title:@"Keyboard Shortcuts\u2026" tag:MorcegoCmdKeyboardShortcuts key:@"/" mods:NSEventModifierFlagCommand];

    NSMenu *bar = [[NSMenu alloc] initWithTitle:@"Morcego"];
    attachMenu(bar, @"Morcego", appMenu);
    attachMenu(bar, @"File", fileMenu);
    attachMenu(bar, @"Edit", editMenu);
    attachMenu(bar, @"View", viewMenu);
    attachMenu(bar, @"Radio", radioMenu);
    attachMenu(bar, @"Band", bandMenu);
    attachMenu(bar, @"Sky", skyMenu);
    attachMenu(bar, @"Window", windowMenu);
    attachMenu(bar, @"Help", helpMenu);
    NSApp.mainMenu = bar;
    NSApp.windowsMenu = windowMenu;
    NSApp.helpMenu = helpMenu;
}

- (BOOL)validateMenuItem:(NSMenuItem *)item {
    if (item == self.login) {
        morcego_login_mark(item);
        return YES;
    }
    if (item == self.item) return YES;
    if (item.action == @selector(command:)) {
        int32_t tag = (int32_t)item.tag;
        item.state = [self checkedFor:tag];
        return [self commandEnabled:tag];
    }
    return YES;
}

// The UI shell owns the application delegate. Intercept only the open-documents
// Apple event, on the main thread, leaving activation and termination to the shell.
- (void)willLaunch:(NSNotification *)note {
    [NSAppleEventManager.sharedAppleEventManager setEventHandler:self
        andSelector:@selector(openDocuments:reply:) forEventClass:kCoreEventClass andEventID:kAEOpenDocuments];
}
- (void)openDocuments:(NSAppleEventDescriptor *)event reply:(NSAppleEventDescriptor *)reply {
    NSAppleEventDescriptor *items = [event paramDescriptorForKeyword:keyDirectObject];
    for (NSInteger i = 1; i <= items.numberOfItems; ++i) {
        NSURL *url = [[items descriptorAtIndex:i] coerceToDescriptorType:typeFileURL].fileURLValue;
        if (!url.isFileURL) continue;
        NSString *ext = url.pathExtension;
        if (![ext isEqualToString:@"sigmf-meta"] && ![ext isEqualToString:@"sigmf-data"]) continue;
        [self.documents addObject:url.path];
        break;  // Both halves may have been selected together.
    }
}
@end

static MorcegoDock *dock;

// The toolbar popup shares actions, validation and checkmarks with the Band menu.
// Only this copy shows the frequencies to which each choice will return.
void morcego_dock_bands(float x, float y, const uint8_t *bytes, uint64_t length) {
    @autoreleasepool {
        NSWindow *window = NSApp.keyWindow;
        if (!window || window.attachedSheet || ![dock commandEnabled:MorcegoCmdBandFm]) return;
        NSString *text = [[NSString alloc] initWithBytes:bytes length:length encoding:NSUTF8StringEncoding];
        NSArray<NSString *> *frequencies = [text componentsSeparatedByString:@"\n"];
        NSMenu *popup = [[NSMenu alloc] initWithTitle:@"Band"];
        for (int tag = MorcegoCmdBandFm; tag <= MorcegoCmdBandPmr; ++tag) {
            NSMenuItem *item = [dock.byTag[@(tag)] copy];
            if (popup.numberOfItems < (NSInteger)frequencies.count) item.subtitle = frequencies[popup.numberOfItems];
            [popup addItem:item];
        }
        NSView *view = window.contentView;
        [popup popUpMenuPositioningItem:nil atLocation:NSMakePoint(x, view.flipped ? y : NSHeight(view.bounds) - y) inView:view];
    }
}

// Register before Window.open finishes launching and receives Finder's first event.
void morcego_dock_prepare(void) {
    @autoreleasepool {
        if (dock) return;
        dock = [[MorcegoDock alloc] init];
        dock.documents = [NSMutableArray array];
        [NSNotificationCenter.defaultCenter addObserver:dock selector:@selector(willLaunch:)
            name:NSApplicationWillFinishLaunchingNotification object:nil];
    }
}

const char *morcego_dock_document(void) {
    if (!dock.documents.count) return "";
    dock.lastDocument = dock.documents.firstObject;
    [dock.documents removeObjectAtIndex:0];
    return dock.lastDocument.UTF8String;
}

// Once the app has its menus.
void morcego_dock_open(void) {
    @autoreleasepool {
        [dock willLaunch:nil];
        [NSDistributedNotificationCenter.defaultCenter addObserver:dock selector:@selector(settingsRequested:)
            name:@"app.morcego.showSettings" object:nil];
        [dock buildMainMenu];
        [dock applyState];
    }
}

void morcego_dock_settings(void) {
    @autoreleasepool {
        [NSDistributedNotificationCenter.defaultCenter postNotificationName:@"app.morcego.showSettings"
            object:nil userInfo:nil deliverImmediately:YES];
    }
}

// Surface each approval once. A background request mustn't take the keyboard
// away from someone typing in another application.
void morcego_dock_attention(void) {
    @autoreleasepool {
        if (!NSApp.active) {
            [NSApp requestUserAttention:NSInformationalRequest];
            return;
        }
        for (NSWindow *window in NSApp.windows) {
            if (!window.canBecomeMainWindow) continue;
            if (window.miniaturized) [window deminiaturize:nil];
            [window makeKeyAndOrderFront:nil];
            break;
        }
    }
}

// The receiver calls only when its state changes. No idle animation timer.
void morcego_dock_show(int32_t awake, int32_t recording) {
    @autoreleasepool {
        morcego_icon_show(awake != 0);
        NSApp.dockTile.badgeLabel = recording ? @"REC" : nil;
    }
}

void morcego_dock_undo(const uint8_t *text, uint64_t len) {
    @autoreleasepool {
        dock.byTag[@(MorcegoCmdUndo)].title = [[NSString alloc] initWithBytes:text length:len encoding:NSUTF8StringEncoding];
    }
}

void morcego_dock_tick(int32_t on) {
    @autoreleasepool {
        MorcegoDock *d = dock;
        if (d.item) d.item.state = on ? NSControlStateValueOn : NSControlStateValueOff;
    }
}

// Whether the menu bar switch was used since the last look.
int32_t morcego_dock_switched(void) {
    MorcegoDock *d = dock;
    if (!d) return 0;
    int32_t switched = d.switched;
    d.switched = 0;
    return switched;
}

// The next command chosen from the main menu, or 0 when there is none.
int32_t morcego_dock_cmd(void) {
    @autoreleasepool {
        MorcegoDock *d = dock;
        return d ? [d dequeue] : 0;
    }
}

void morcego_dock_scope(int32_t receiver, int32_t jump, int32_t sidebar) {
    dock.restricted = !receiver;
    dock.canJump = jump != 0;
    dock.canToggleSidebar = sidebar != 0;
}

// The live state the main menu checks and enables. Call on the main thread.
void morcego_dock_sync(int32_t band, int32_t sky, int32_t muted, int32_t asleep,
                       int32_t taping, int32_t keeping, int32_t paused, int32_t inspector, int32_t demo,
                       int32_t can_undo, int32_t theme, int32_t raw, int32_t hunting, int32_t scanning, int32_t replaying, int32_t sidebar,
                       int32_t controls, int32_t pinned, int32_t canHuntPins) {
    @autoreleasepool {
        MorcegoDock *d = dock;
        if (!d) return;
        // The window calls this only when MenuState changes.
        if (d.band != band || d.sky != (sky != 0)) morcego_window_mode(band, sky != 0);
        d.band = band;
        d.theme = theme;
        d.sky = sky != 0;
        d.muted = muted != 0;
        d.asleep = asleep != 0;
        d.taping = taping != 0;
        d.keeping = keeping != 0;
        d.paused = paused != 0;
        d.inspector = inspector != 0;
        d.sidebar = sidebar != 0;
        d.controls = controls != 0;
        d.pinned = pinned != 0;
        d.canHuntPins = canHuntPins != 0;
        d.demo = demo != 0;
        d.canUndo = can_undo != 0;
        d.raw = raw != 0;
        d.hunting = hunting != 0;
        d.scanning = scanning != 0;
        d.replaying = replaying != 0;
        [d applyState];
    }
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
