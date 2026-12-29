#import "dialogs_macos.h"

// pkg/ui's borrowed NSWindow, valid within the autorelease pool.
extern void *blood_mac_nswindow(uint64_t host);

static NSAppearance *appearance(int32_t theme) {
    if (theme == 0) return nil;
    return [NSAppearance appearanceNamed:theme == 1 ? NSAppearanceNameDarkAqua : NSAppearanceNameAqua];
}

// Blood pumps AppKit events itself. Closing a key panel or sheet can otherwise
// leave the main window visible with no window receiving keystrokes.
static void restoreFocus(NSWindow *main) {
    if (NSApp.active && !NSApp.keyWindow && main.visible) [(main.attachedSheet ?: main) makeKeyWindow];
}

@interface MorcegoSettings : NSPanel
@property(strong) NSSegmentedControl *theme, *air, *fm, *access;
@property(strong) NSButton *keys, *tap, *frequency;
@property(strong) NSTextField *note;
@property(strong) NSMutableArray<NSString *> *choices;
@property(strong) NSString *lastChoice;
@end

@implementation MorcegoSettings
- (void)cancelOperation:(id)sender { [self performClose:sender]; }

- (void)close {
    NSWindow *main = self.keyWindow ? NSApp.mainWindow : nil;
    [super close];
    restoreFocus(main);
}

- (void)changed:(NSControl *)control {
    // Send absolute values: other listeners can update the preferences too.
    NSInteger index = [control isKindOfClass:NSSegmentedControl.class]
        ? ((NSSegmentedControl *)control).selectedSegment : ((NSButton *)control).state;
    if (index < 0) return;
    [self.choices addObject:[control.identifier componentsSeparatedByString:@","][index]];
}

- (NSSegmentedControl *)segments:(NSArray<NSString *> *)labels name:(NSString *)name keys:(NSString *)keys {
    NSSegmentedControl *s = [NSSegmentedControl segmentedControlWithLabels:labels
        trackingMode:NSSegmentSwitchTrackingSelectOne target:self action:@selector(changed:)];
    s.accessibilityLabel = name;
    s.identifier = keys;
    return s;
}

- (NSButton *)check:(NSString *)title keys:(NSString *)keys {
    NSButton *button = [NSButton checkboxWithTitle:title target:self action:@selector(changed:)];
    button.identifier = keys;
    return button;
}

- (instancetype)init {
    if (!(self = [super initWithContentRect:NSMakeRect(0, 0, 440, 340)
        styleMask:NSWindowStyleMaskTitled | NSWindowStyleMaskClosable
        backing:NSBackingStoreBuffered defer:NO])) return nil;
    self.title = @"Settings";
    self.releasedWhenClosed = NO;
    self.hidesOnDeactivate = NO;
    self.collectionBehavior = NSWindowCollectionBehaviorFullScreenAuxiliary;
    self.choices = [NSMutableArray array];
    self.theme = [self segments:@[@"System", @"Light", @"Dark"] name:@"Appearance" keys:@"system,light,dark"];
    self.keys = [self check:@"Enable single-key shortcuts" keys:@"keysOff,keysOn"];
    self.tap = [self check:@"Use trackpad haptics" keys:@"tapOff,tapOn"];
    self.frequency = [self check:@"Show frequency in menu bar" keys:@"titleOff,titleOn"];
    self.air = [self segments:@[@"25 kHz", @"8.33 kHz"] name:@"Airband spacing" keys:@"air25,air833"];
    self.fm = [self segments:@[@"50 µs", @"75 µs"] name:@"FM de-emphasis" keys:@"fm50,fm75"];
    self.access = [self segments:@[@"Observe", @"Ask", @"Co-Pilot"] name:@"Agent access" keys:@"observe,ask,copilot"];
    self.note = [NSTextField wrappingLabelWithString:@""];
    self.note.font = [NSFont systemFontOfSize:NSFont.smallSystemFontSize];
    self.note.textColor = NSColor.secondaryLabelColor;
    [self.note.widthAnchor constraintEqualToConstant:250].active = YES;
    [self.note.heightAnchor constraintGreaterThanOrEqualToConstant:32].active = YES;
    NSGridView *grid = [NSGridView gridViewWithViews:@[
        @[[NSTextField labelWithString:@"Appearance:"], self.theme],
        @[NSGridCell.emptyContentView, self.keys],
        @[NSGridCell.emptyContentView, self.tap],
        @[NSGridCell.emptyContentView, self.frequency],
        @[[NSTextField labelWithString:@"Airband spacing:"], self.air],
        @[[NSTextField labelWithString:@"FM de-emphasis:"], self.fm],
        @[[NSTextField labelWithString:@"Agent access:"], self.access],
        @[NSGridCell.emptyContentView, self.note],
    ]];
    grid.columnSpacing = 10;
    grid.rowSpacing = 8;
    grid.yPlacement = NSGridCellPlacementCenter;
    [grid columnAtIndex:0].xPlacement = NSGridCellPlacementTrailing;
    [grid columnAtIndex:1].xPlacement = NSGridCellPlacementLeading;
    for (NSNumber *i in @[@0, @3, @5]) [grid rowAtIndex:i.integerValue].bottomPadding = 10;
    grid.translatesAutoresizingMaskIntoConstraints = NO;
    [self.contentView addSubview:grid];
    [NSLayoutConstraint activateConstraints:@[
        [grid.leadingAnchor constraintEqualToAnchor:self.contentView.leadingAnchor constant:24],
        [grid.trailingAnchor constraintEqualToAnchor:self.contentView.trailingAnchor constant:-24],
        [grid.topAnchor constraintEqualToAnchor:self.contentView.topAnchor constant:24],
        [grid.bottomAnchor constraintEqualToAnchor:self.contentView.bottomAnchor constant:-16],
    ]];
    [self setContentSize:self.contentView.fittingSize];
    [self center];
    [self setFrameAutosaveName:@"Morcego Settings"];
    return self;
}
@end

static MorcegoSettings *settings;
void morcego_settings_sync(int32_t show, int32_t theme, int32_t keys, int32_t tap,
                           int32_t title, int32_t fine, int32_t us, int32_t access) {
    @autoreleasepool {
        if (!settings && !show) return;
        if (!settings) settings = [MorcegoSettings new];
        settings.appearance = appearance(theme);
        settings.theme.selectedSegment = theme == 1 ? 2 : theme == 2 ? 1 : 0;
        settings.keys.state = keys;
        settings.tap.state = tap;
        settings.frequency.state = title;
        settings.air.selectedSegment = fine;
        settings.fm.selectedSegment = us == 50 ? 0 : 1;
        settings.access.selectedSegment = access;
        settings.note.stringValue = access == 0 ? @"Agents can only read the radio’s status."
            : access == 1 ? @"Approve each change before it happens."
            : @"Agents can tune the radio. Choose Take Over to regain control.";
        if (show) [settings makeKeyAndOrderFront:nil];
    }
}

const char *morcego_settings_choice(void) {
    if (!settings.choices.count) return "";
    settings.lastChoice = settings.choices.firstObject;
    [settings.choices removeObjectAtIndex:0];
    return settings.lastChoice.UTF8String;
}

static NSAlert *recording;
static int32_t answer;

BOOL morcego_close_sheet(void) {
    NSWindow *sheet = recording.window;
    if (!sheet || (NSApp.keyWindow != sheet && NSApp.keyWindow != sheet.sheetParent)) return NO;
    [sheet.sheetParent endSheet:sheet returnCode:NSAlertSecondButtonReturn];
    return YES;
}

// Zero while waiting, 1 to keep recording, 2 to save and switch to Sky.
int32_t morcego_recording_sheet(uint64_t host, int32_t ask, int32_t taping, int32_t keeping, int32_t theme) {
    @autoreleasepool {
        if (!ask) {
            NSWindow *sheet = recording.window;
            recording = nil;
            [sheet.sheetParent endSheet:sheet returnCode:NSAlertSecondButtonReturn];
            return 0;
        }
        if (recording && answer) {
            recording = nil;
            return answer;
        }
        if (recording) return 0;
        NSWindow *parent = (__bridge NSWindow *)blood_mac_nswindow(host);
        if (!parent || parent.attachedSheet || (!taping && !keeping)) return 1;
        answer = 0;
        recording = [NSAlert new];
        recording.messageText = @"Stop recording and open Sky?";
        NSString *what = taping && keeping ? @"the audio recording and the raw capture"
                       : taping ? @"the audio recording" : @"the raw capture";
        recording.informativeText = [NSString stringWithFormat:@"Morcego will save %@ before switching to Sky.", what];
        [recording addButtonWithTitle:@"Save and Open Sky"].keyEquivalent = @"\r";
        [recording addButtonWithTitle:@"Keep Recording"].keyEquivalent = @"\e";
        recording.window.appearance = appearance(theme);
        __weak NSAlert *presented = recording;
        __weak NSWindow *receiver = parent;
        [recording beginSheetModalForWindow:parent completionHandler:^(NSModalResponse result) {
            // A remote source change can retire the sheet before AppKit finishes dismissing it.
            if (recording && recording == presented) answer = result == NSAlertFirstButtonReturn ? 2 : 1;
            // AppKit orders out the sheet after calling its completion handler.
            dispatch_async(dispatch_get_main_queue(), ^{ restoreFocus(receiver); });
        }];
        return 0;
    }
}

// --screenshot normally reads the receiver's Metal texture. AppKit draws these
// windows separately, so capture the front dialog's own view when it is open.
int32_t morcego_dialog_snapshot(const uint8_t *path, uint64_t len) {
    @autoreleasepool {
        NSWindow *window = recording.window ?: settings;
        if (!window.visible) return 0;
        NSView *view = window.contentView.superview;
        [window displayIfNeeded];
        NSBitmapImageRep *rep = [view bitmapImageRepForCachingDisplayInRect:view.bounds];
        if (!rep) return 0;
        [view cacheDisplayInRect:view.bounds toBitmapImageRep:rep];
        // AppKit composites translucent sheet materials in the window server,
        // outside the cached view. Give exported text an opaque background.
        [NSGraphicsContext saveGraphicsState];
        NSGraphicsContext.currentContext = [NSGraphicsContext graphicsContextWithBitmapImageRep:rep];
        [window.effectiveAppearance performAsCurrentDrawingAppearance:^{
            [NSColor.windowBackgroundColor setFill];
            NSRectFillUsingOperation(view.bounds, NSCompositingOperationDestinationOver);
        }];
        [NSGraphicsContext restoreGraphicsState];
        NSString *file = [[NSString alloc] initWithBytes:path length:len encoding:NSUTF8StringEncoding];
        return [[rep representationUsingType:NSBitmapImageFileTypePNG properties:@{}] writeToFile:file atomically:YES];
    }
}
