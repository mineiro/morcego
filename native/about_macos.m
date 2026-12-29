// Dock picker adapted from Leech (licences/Leech.txt).
// The two processes share a preference. The icon on disk always belongs to Finder.
#import "about_macos.h"

static NSString *const iconKey = @"MorcegoDockIcon";

@interface MorcegoIcons : NSObject
@property(strong) NSMenu *menu;
@property(strong) NSMenuItem *selected;
@property(strong) NSImageView *tile;
@property BOOL awake;
@property(strong) NSPanel *panel;
@property(strong) NSImageView *preview;
@property(strong) NSStackView *picker;
@property(strong) NSTextField *caption;
@property(strong) NSDictionary<NSString *, NSImage *> *sleeping;
- (void)refresh;
- (void)showAbout;
@end

static NSImage *picture(NSString *name, NSString *directory) {
    NSURL *url = [NSBundle.mainBundle URLForResource:name withExtension:@"png" subdirectory:directory];
    return url ? [[NSImage alloc] initWithContentsOfURL:url] : nil;
}

static NSImage *thumbnail(NSImage *image, CGFloat side) {
    NSImage *small = [image copy];
    small.size = NSMakeSize(side, side);
    return small;
}

@implementation MorcegoIcons
- (instancetype)init {
    if (!(self = [super init])) return nil;
    _menu = [[NSMenu alloc] initWithTitle:@"Dock Icon"];
    NSMutableDictionary<NSString *, NSImage *> *sleeping = [NSMutableDictionary dictionary];
    for (NSString *title in @[@"Original", @"Twilight", @"Grape", @"Echo", @"Fuzz", @"Blood"]) {
        BOOL original = [title isEqualToString:@"Original"];
        NSString *name = title.lowercaseString;
        NSImage *image = original ? picture(@"awake", nil) : picture(name, @"alternates");
        if (original && !image) break; // Bare command line build.
        if (!image) continue;
        NSImage *rest = original ? picture(@"asleep", nil) : picture([name stringByAppendingString:@"-asleep"], @"alternates");
        sleeping[title] = rest ?: image;
        NSMenuItem *item = [_menu addItemWithTitle:title action:@selector(choose:) keyEquivalent:@""];
        item.target = self;
        item.image = thumbnail(image, 32);
        item.representedObject = image;
    }
    _sleeping = [sleeping copy];
    if (_menu.numberOfItems) {
        [NSUserDefaults.standardUserDefaults addObserver:self forKeyPath:iconKey options:0 context:NULL];
        [self readChoice];
    }
    return self;
}

- (void)readChoice {
    NSString *name = [NSUserDefaults.standardUserDefaults stringForKey:iconKey];
    NSMenuItem *item = (name ? [self.menu itemWithTitle:name] : nil) ?: self.menu.itemArray.firstObject;
    if (item == self.selected) return;
    self.selected.state = NSControlStateValueOff;
    self.selected = item;
    item.state = NSControlStateValueOn;
    [self refresh];
}

- (void)observeValueForKeyPath:(NSString *)path ofObject:(id)object
                        change:(NSDictionary *)change context:(void *)context {
    // A choice in the menu bar's About panel can arrive on a background thread.
    dispatch_async(dispatch_get_main_queue(), ^{ [self readChoice]; });
}

- (void)choose:(NSMenuItem *)item {
    [NSUserDefaults.standardUserDefaults setObject:item.title forKey:iconKey];
    [self readChoice];
}

- (void)pick:(NSButton *)button {
    [self choose:[self.menu itemAtIndex:button.tag]];
}

- (void)refresh {
    if (!self.selected) return;
    // Original uses the system's Icon Composer appearance while resting.
    BOOL resting = !self.awake && self.selected == self.menu.itemArray.firstObject;
    NSImage *image = self.awake ? self.selected.representedObject : (self.sleeping[self.selected.title] ?: self.selected.representedObject);
    if (self.tile) {
        self.tile.image = image;
        NSApp.dockTile.contentView = resting ? nil : self.tile;
        [NSApp.dockTile display];
    }
    if (!self.panel) return;
    self.preview.image = resting && self.tile ? NSApp.applicationIconImage : image;
    self.preview.accessibilityLabel = self.selected.title;
    self.caption.stringValue = [NSString stringWithFormat:@"Dock icon: %@", self.selected.title];
    for (NSButton *button in self.picker.arrangedSubviews) {
        BOOL chosen = [self.menu itemAtIndex:button.tag] == self.selected;
        button.layer.borderWidth = chosen ? 2 : 0;
        button.layer.borderColor = NSColor.controlAccentColor.CGColor;
        button.accessibilitySelected = chosen;
    }
}

static NSTextField *label(NSString *text, CGFloat size, NSFontWeight weight, NSColor *color) {
    NSTextField *field = [NSTextField labelWithString:text];
    field.font = [NSFont systemFontOfSize:size weight:weight];
    field.textColor = color;
    field.alignment = NSTextAlignmentCenter;
    return field;
}

- (void)openLink:(NSButton *)button {
    NSURL *url = button.tag == 0 ? [NSURL URLWithString:@"https://github.com/mineiro/morcego"]
               : button.tag == 1 ? [NSURL URLWithString:@"https://github.com/anomalyco/blood"]
               : [NSBundle.mainBundle URLForResource:@"Licences" withExtension:nil];
    if (url) [NSWorkspace.sharedWorkspace openURL:url];
}

- (NSPanel *)makePanel {
    NSBundle *app = NSBundle.mainBundle;
    NSString *version = [app objectForInfoDictionaryKey:@"CFBundleShortVersionString"];
    NSString *copyright = [app objectForInfoDictionaryKey:@"NSHumanReadableCopyright"];
    NSStackView *column = [NSStackView stackViewWithViews:@[]];
    column.orientation = NSUserInterfaceLayoutOrientationVertical;
    column.alignment = NSLayoutAttributeCenterX;
    column.spacing = 5;
    column.edgeInsets = NSEdgeInsetsMake(20, 32, 24, 32);
    self.preview = [NSImageView imageViewWithImage:NSApp.applicationIconImage];
    self.preview.imageScaling = NSImageScaleProportionallyUpOrDown;
    [self.preview.widthAnchor constraintEqualToConstant:136].active = YES;
    [self.preview.heightAnchor constraintEqualToConstant:136].active = YES;
    [column addArrangedSubview:self.preview];
    [column addArrangedSubview:label(@"Morcego", 26, NSFontWeightBold, NSColor.labelColor)];
    NSTextField *build = label(version ? [@"Version " stringByAppendingString:version] : @"Development build",
                               12, NSFontWeightRegular, NSColor.secondaryLabelColor);
    [column addArrangedSubview:build];
    [column setCustomSpacing:14 afterView:build];
    NSTextField *summary = label(@"A software-defined radio for the Mac.", 14, NSFontWeightRegular, NSColor.labelColor);
    [column addArrangedSubview:summary];
    [column setCustomSpacing:20 afterView:summary];
    if (self.menu.numberOfItems > 1) {
        self.caption = label(@"Dock icon", 12, NSFontWeightMedium, NSColor.secondaryLabelColor);
        [column addArrangedSubview:self.caption];
        self.picker = [NSStackView stackViewWithViews:@[]];
        self.picker.spacing = 6;
        self.picker.distribution = NSStackViewDistributionEqualSpacing;
        self.picker.accessibilityLabel = @"Dock icon";
        for (NSMenuItem *item in self.menu.itemArray) {
            NSImage *icon = thumbnail(item.representedObject, 60);
            NSButton *button = [NSButton buttonWithImage:icon target:self action:@selector(pick:)];
            button.tag = [self.menu indexOfItem:item];
            button.bordered = NO;
            button.toolTip = item.title;
            button.accessibilityLabel = item.title;
            button.wantsLayer = YES;
            button.layer.cornerRadius = 14;
            [button.widthAnchor constraintEqualToConstant:62].active = YES;
            [button.heightAnchor constraintEqualToConstant:62].active = YES;
            [self.picker addArrangedSubview:button];
        }
        [column addArrangedSubview:self.picker];
        [column setCustomSpacing:20 afterView:self.picker];
    }
    NSStackView *links = [NSStackView stackViewWithViews:@[]];
    links.spacing = 12;
    for (NSString *title in @[@"GitHub", @"Built with Blood", @"Licences"]) {
        if ([title isEqualToString:@"Licences"] && ![app URLForResource:@"Licences" withExtension:nil]) continue;
        NSButton *button = [NSButton buttonWithTitle:title target:self action:@selector(openLink:)];
        button.tag = links.arrangedSubviews.count;
        button.bordered = NO;
        button.font = [NSFont systemFontOfSize:12];
        button.contentTintColor = NSColor.linkColor;
        [links addArrangedSubview:button];
    }
    [column addArrangedSubview:links];
    if (copyright) {
        NSString *lines = [copyright stringByReplacingOccurrencesOfString:@". " withString:@".\n"];
        NSTextField *credit = label(lines, 11, NSFontWeightRegular, NSColor.secondaryLabelColor);
        credit.usesSingleLineMode = NO;
        [column addArrangedSubview:credit];
    }
    NSSize size = column.fittingSize;
    CGFloat width = MAX(360, size.width + column.edgeInsets.left + column.edgeInsets.right);
    NSPanel *panel = [[NSPanel alloc] initWithContentRect:NSMakeRect(0, 0, width, size.height)
        styleMask:NSWindowStyleMaskTitled | NSWindowStyleMaskClosable | NSWindowStyleMaskFullSizeContentView
        backing:NSBackingStoreBuffered defer:NO];
    panel.title = @"About Morcego";
    panel.titleVisibility = NSWindowTitleHidden;
    panel.titlebarAppearsTransparent = YES;
    panel.movableByWindowBackground = YES;
    panel.releasedWhenClosed = NO;
    panel.contentView = column;
    [panel center];
    return panel;
}

- (void)showAbout {
    if (!self.panel) self.panel = [self makePanel];
    if (self.selected) [self refresh];
    [NSApp activate];
    [self.panel makeKeyAndOrderFront:nil];
}
@end

static MorcegoIcons *icons;
static BOOL receiverOn;

void morcego_about(void) {
    if (!icons) icons = [MorcegoIcons new];
    icons.awake = receiverOn;
    [icons showAbout];
}

NSMenu *morcego_icon_menu(void) {
    if (!icons) icons = [MorcegoIcons new];
    if (!icons.selected) return nil;
    icons.awake = receiverOn;
    icons.tile = [NSImageView imageViewWithImage:icons.selected.representedObject];
    icons.tile.imageScaling = NSImageScaleProportionallyUpOrDown;
    [icons refresh];
    return icons.menu.numberOfItems > 1 ? icons.menu : nil;
}

void morcego_icon_show(BOOL awake) {
    receiverOn = awake;
    if (!icons || icons.awake == awake) return;
    icons.awake = awake;
    [icons refresh];
}
