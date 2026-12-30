#import "gestures_macos.h"

extern void *blood_mac_nswindow(uint64_t host);
extern uint64_t blood_ui_post_event(uint64_t host, uint64_t kind, uint64_t mods, int64_t a, int64_t b);

// Only a captured drag owns the hand cursor. Restore the previous cursor
// on release, cancellation, focus loss or teardown.
static BOOL grabbing;
void morcego_grabbing(uint64_t host, int32_t down) {
    if (down && !grabbing) {
        NSWindow *window = (__bridge NSWindow *)blood_mac_nswindow(host);
        if (!window.keyWindow || window.attachedSheet || NSApp.modalWindow) return;
        [NSCursor.closedHandCursor push];
        grabbing = YES;
    } else if (!down && grabbing) {
        [NSCursor pop];
        grabbing = NO;
    }
}

// Keep the shell's event ordering and coordinate system. No global monitor,
// gesture recognizer on a parent view, or change to the window's responder.
static id monitor;
void morcego_gestures(uint64_t host) {
    morcego_grabbing(0, 0);
    if (monitor) {
        [NSEvent removeMonitor:monitor];
        monitor = nil;
    }
    if (!host) return;
    __weak NSWindow *receiver = (__bridge NSWindow *)blood_mac_nswindow(host);
    NSEventMask mask = NSEventMaskMagnify | NSEventMaskSmartMagnify | NSEventMaskRightMouseDown;
    monitor = [NSEvent addLocalMonitorForEventsMatchingMask:mask handler:^NSEvent *(NSEvent *event) {
        NSWindow *window = receiver;
        if (!window || event.window != window || window.attachedSheet || NSApp.modalWindow) return event;
        NSView *view = window.contentView;
        NSPoint pt = [view convertPoint:event.locationInWindow fromView:nil];
        if (!NSPointInRect(pt, view.bounds)) return event;
        NSView *hit = [view hitTest:[view convertPoint:pt toView:view.superview]];
        if ([hit isKindOfClass:NSTextView.class] || [hit isKindOfClass:NSControl.class]) return event;
        uint64_t kind = event.type == NSEventTypeRightMouseDown ? MorcegoContext : MorcegoSmartZoom;
        uint64_t scale = 0;
        if (event.type == NSEventTypeMagnify) {
            if (event.phase == NSEventPhaseCancelled || !isfinite(event.magnification) || !event.magnification) return event;
            kind = MorcegoPinch;
            scale = llround(1e6 * fmin(10, fmax(0.1, 1 + event.magnification)));
        }
        CGFloat y = view.flipped ? pt.y : NSMaxY(view.bounds) - pt.y;
        return blood_ui_post_event(host, kind, scale, llround(pt.x * 16), llround(y * 16)) ? nil : event;
    }];
}

@interface MorcegoMenuChoice : NSObject
@property int32_t index;
@end
@implementation MorcegoMenuChoice
- (void)choose:(NSMenuItem *)item { self.index = (int32_t)item.tag; }
@end

// Return the one-based line number, or zero if dismissed. The menu runs
// on AppKit's tracking loop, including keyboard navigation and Escape.
int32_t morcego_context(uint64_t host, float x, float y, const uint8_t *labels, uint64_t length) {
    @autoreleasepool {
        NSWindow *window = (__bridge NSWindow *)blood_mac_nswindow(host);
        if (!window.visible || window.attachedSheet || NSApp.modalWindow) return 0;
        NSView *view = window.contentView;
        NSPoint pt = NSMakePoint(x, view.flipped ? y : NSMaxY(view.bounds) - y);
        NSMenu *menu = [[NSMenu alloc] initWithTitle:@"Morcego"];
        MorcegoMenuChoice *choice = [MorcegoMenuChoice new];
        NSString *text = [[NSString alloc] initWithBytes:labels length:length encoding:NSUTF8StringEncoding];
        for (NSString *title in [text componentsSeparatedByString:@"\n"]) {
            if (!title.length) {
                [menu addItem:NSMenuItem.separatorItem];
                continue;
            }
            NSMenuItem *item = [menu addItemWithTitle:title action:@selector(choose:) keyEquivalent:@""];
            item.target = choice;
            item.tag = menu.numberOfItems;
        }
        [menu popUpMenuPositioningItem:nil atLocation:pt inView:view];
        return choice.index;
    }
}
