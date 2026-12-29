#import <AppKit/AppKit.h>
#import "about_macos.h"
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
extern void morcego_dock_prepare(void), morcego_dock_open(void), morcego_dock_show(int32_t, int32_t);
extern void check_dialogs(void);
#define CHECK(c) do { if (!(c)) { fprintf(stderr, "icon check failed at line %d: %s\n", __LINE__, #c); exit(1); } } while (0)
static NSString *const key = @"MorcegoDockIcon";
static NSUserDefaults *d;
static NSArray<NSString *> *titles(void) { return @[@"Original", @"Twilight", @"Grape", @"Echo", @"Fuzz", @"Blood"]; }
static NSString *file(int i, BOOL asleep) { NSString *s = i ? [titles()[i] lowercaseString] : @"awake"; return asleep && i ? [s stringByAppendingString:@"-asleep"] : s; }
static BOOL same(NSImage *got, NSString *name, NSString *dir) {
    NSURL *u = [NSBundle.mainBundle URLForResource:name withExtension:@"png" subdirectory:dir];
    NSImage *want = u ? [[NSImage alloc] initWithContentsOfURL:u] : nil;
    return got && want && [[got TIFFRepresentation] isEqualToData:want.TIFFRepresentation]; }
static NSMenu *openApp(void) {
    [NSApplication sharedApplication]; CHECK([NSApp setActivationPolicy:NSApplicationActivationPolicyAccessory]);
    morcego_dock_prepare(); [NSApp finishLaunching]; morcego_dock_open(); CHECK(!NSApp.isActive && NSApp.windows.count == 0);
    NSMenuItem *top = NSApp.mainMenu.itemArray.firstObject, *item = [top.submenu itemWithTitle:@"Dock Icon"];
    CHECK([top.title isEqual:@"Morcego"] && item.submenu != nil); return item.submenu; }
static void expect(NSMenu *menu, int chosen) { NSArray *names = titles(); CHECK(menu.numberOfItems == 6);
    for (int i = 0; i < 6; i++) { NSMenuItem *m = [menu itemAtIndex:i];
        CHECK([m.title isEqual:names[i]] && m.state == (i == chosen ? NSControlStateValueOn : NSControlStateValueOff)); } }
static void checkMenu(NSMenu *menu) { for (int i = 0; i < 6; i++) { NSMenuItem *m = [menu itemAtIndex:i];
        CHECK(m.image.isValid && m.image.size.width == 32 && m.image.size.height == 32);
        CHECK(same(m.representedObject, file(i, NO), i ? @"alternates" : nil)); } }
static void pose(NSMenu *menu, int i, BOOL awake) { NSView *view = NSApp.dockTile.contentView;
    if (!i && !awake) { CHECK(view == nil); return; }
    CHECK([view isKindOfClass:NSImageView.class]); NSImage *image = ((NSImageView *)view).image;
    CHECK(awake ? image == [menu itemAtIndex:i].representedObject : same(image, file(i, YES), @"alternates")); }
static void choose(NSMenu *menu, int i) {
    [menu update]; NSMenuItem *m = [menu itemAtIndex:i]; CHECK(m.enabled);
    [menu performActionForItemAtIndex:i]; expect(menu, i); CHECK([[d stringForKey:key] isEqual:m.title]); }
static void show(NSMenu *menu, int i, BOOL awake, BOOL recording) {
    morcego_dock_show(awake, recording); pose(menu, i, awake);
    CHECK(recording ? [NSApp.dockTile.badgeLabel isEqual:@"REC"] : NSApp.dockTile.badgeLabel.length == 0); }
static void run(NSArray<NSString *> *args) {
    NSTask *task = [NSTask new]; task.executableURL = NSBundle.mainBundle.executableURL; task.arguments = args;
    NSError *error = nil; CHECK([task launchAndReturnError:&error]); [task waitUntilExit]; CHECK(task.terminationStatus == 0); }
static void waitFor(NSMenu *menu, int i) {
    NSDate *limit = [NSDate dateWithTimeIntervalSinceNow:3];
    while ([menu itemAtIndex:i].state != NSControlStateValueOn && limit.timeIntervalSinceNow > 0)
        [[NSRunLoop currentRunLoop] runMode:NSDefaultRunLoopMode beforeDate:[NSDate dateWithTimeIntervalSinceNow:0.05]];
    expect(menu, i); }
int main(int argc, char **argv) {
    @autoreleasepool {
        NSString *ident = NSBundle.mainBundle.bundleIdentifier; CHECK([ident hasPrefix:@"app.morcego.iconcheck."]);
        d = NSUserDefaults.standardUserDefaults; NSString *mode = argc > 1 ? [NSString stringWithUTF8String:argv[1]] : @"full";
        NSMenu *menu; int i;
        if ([mode isEqual:@"dialogs"]) {
            [NSApplication sharedApplication];
            if (NSApp.activationPolicy != NSApplicationActivationPolicyRegular)
                CHECK([NSApp setActivationPolicy:NSApplicationActivationPolicyRegular]);
            morcego_dock_prepare();
            [NSApp finishLaunching];
            morcego_dock_open();
            check_dialogs();
            return 0;
        }
        if ([mode isEqual:@"pick"]) { choose(openApp(), 1); [d synchronize]; return 0; }
        if ([mode isEqual:@"probe"]) {
            i = atoi(argv[2]); menu = openApp(); expect(menu, i); pose(menu, i, NO); CHECK(NSApp.dockTile.badgeLabel.length == 0);
            show(menu, i, YES, NO); show(menu, i, YES, YES); show(menu, i, NO, YES); show(menu, i, NO, NO);
            CHECK([[d stringForKey:@"Unrelated"] isEqual:@"keep"]); return 0; }
        [d removePersistentDomainForName:ident]; [d setObject:@"keep" forKey:@"Unrelated"];
        [d removeObjectForKey:key]; [d synchronize];
        menu = openApp(); checkMenu(menu); expect(menu, 0); pose(menu, 0, NO); CHECK(NSApp.dockTile.badgeLabel.length == 0);
        for (i = 0; i < 6; i++) {
            choose(menu, i); pose(menu, i, NO); CHECK(NSApp.dockTile.badgeLabel.length == 0);
            show(menu, i, YES, NO); show(menu, i, YES, YES); show(menu, i, NO, YES); show(menu, i, NO, NO); }
        choose(menu, 0); pose(menu, 0, NO); // Blood back to Original's system fallback, while idle
        choose(menu, 5); pose(menu, 5, NO); [d synchronize]; run(@[@"probe", @"5"]);
        show(menu, 5, YES, NO); run(@[@"pick"]); waitFor(menu, 1); pose(menu, 1, YES);
        show(menu, 1, NO, YES); show(menu, 1, NO, NO);
        for (id bad in @[@"NoSuchIcon", @"", @17, @{@"icon": @"Echo"}]) {
            [d setObject:bad forKey:key]; [d synchronize]; run(@[@"probe", @"0"]); }
        CHECK([[d stringForKey:@"Unrelated"] isEqual:@"keep"]);
        [d removePersistentDomainForName:ident]; [d synchronize];
        puts("ok: six Dock icons, poses, REC badge, persistence, malformed prefs");
    }
    return 0;
}
