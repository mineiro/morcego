#import "window_log_macos.h"
#include <fcntl.h>
#include <sys/stat.h>
#include <unistd.h>

extern void *blood_mac_nswindow(uint64_t host);

// Session-only diagnostics. Observe the receiver itself, never panels, other
// applications or raw key events. No window delegate or frame setters here.
@interface MorcegoWindowLog : NSObject <NSMenuItemValidation>
@property(weak) NSWindow *receiver;
@property(strong) NSURL *url;
@property(strong) NSFileHandle *file;
@property NSTimeInterval start;
@property uint64_t size;
@end

@implementation MorcegoWindowLog
- (void)stop {
    [NSNotificationCenter.defaultCenter removeObserver:self];
    [self.file closeAndReturnError:nil];
    self.file = nil;
}

- (void)record:(NSString *)event {
    NSWindow *w = self.receiver;
    if (!self.file || !w) return;
    NSString *line = [NSString stringWithFormat:
        @"+%.3f %@ frame=%@ content=%@ visible=%@ scale=%.1f zoomed=%d fullscreen=%d live=%d key=%d\n",
        NSProcessInfo.processInfo.systemUptime - self.start, event,
        NSStringFromRect(w.frame), NSStringFromSize(w.contentView.bounds.size),
        NSStringFromRect(w.screen.visibleFrame), w.backingScaleFactor,
        w.zoomed, !!(w.styleMask & NSWindowStyleMaskFullScreen), w.inLiveResize, w.keyWindow];
    NSData *data = [line dataUsingEncoding:NSUTF8StringEncoding];
    if (self.size + data.length > 1024 * 1024) {
        if (![self.file truncateAtOffset:0 error:nil]) { [self stop]; return; }
        self.size = 0;
    }
    if (![self.file writeData:data error:nil]) { [self stop]; return; }
    self.size += data.length;
}

- (void)changed:(NSNotification *)note {
    [self record:note.name];
    if ([note.name isEqual:NSWindowWillCloseNotification]) [self stop];
}

- (void)toggle:(NSMenuItem *)item {
    if (self.file) {
        [self record:@"stop"];
        [self stop];
        return;
    }
    NSWindow *w = self.receiver;
    if (!w || w.attachedSheet) return;
    int fd = open(self.url.fileSystemRepresentation,
                  O_WRONLY | O_CREAT | O_APPEND | O_CLOEXEC | O_NOFOLLOW | O_NONBLOCK, 0600);
    struct stat info;
    if (fd < 0 || fstat(fd, &info) || !S_ISREG(info.st_mode) || info.st_nlink != 1 ||
        info.st_uid != geteuid() || (info.st_mode & 0077)) {
        if (fd >= 0) close(fd);
        NSBeep();
        return;
    }
    self.file = [[NSFileHandle alloc] initWithFileDescriptor:fd closeOnDealloc:YES];
    self.size = info.st_size;
    self.start = NSProcessInfo.processInfo.systemUptime;
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(changed:)
        name:NSApplicationDidChangeScreenParametersNotification object:NSApp];
    for (NSString *name in @[NSWindowDidMoveNotification, NSWindowDidResizeNotification,
            NSWindowWillStartLiveResizeNotification, NSWindowDidEndLiveResizeNotification,
            NSWindowDidChangeScreenNotification, NSWindowDidChangeBackingPropertiesNotification,
            NSWindowDidEnterFullScreenNotification, NSWindowDidExitFullScreenNotification,
            NSWindowDidBecomeKeyNotification, NSWindowDidResignKeyNotification, NSWindowWillCloseNotification])
        [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(changed:) name:name object:w];
    [self record:@"start"];
    if (!self.file) NSBeep();
}

- (void)reveal:(id)sender {
    [NSWorkspace.sharedWorkspace activateFileViewerSelectingURLs:@[self.url]];
}

- (BOOL)validateMenuItem:(NSMenuItem *)item {
    if (item.action == @selector(toggle:)) {
        item.state = self.file ? NSControlStateValueOn : NSControlStateValueOff;
        return self.receiver && !self.receiver.attachedSheet;
    }
    return !self.receiver.attachedSheet && [self.url checkResourceIsReachableAndReturnError:nil];
}
@end

static MorcegoWindowLog *logbook;

void morcego_window_log(uint64_t host, const uint8_t *directory, uint64_t length) {
    @autoreleasepool {
        NSWindow *window = (__bridge NSWindow *)blood_mac_nswindow(host);
        NSString *dir = [[NSString alloc] initWithBytes:directory length:length encoding:NSUTF8StringEncoding];
        if (!window || !dir.length) return;
        [logbook stop];
        logbook = [MorcegoWindowLog new];
        logbook.receiver = window;
        logbook.url = [[NSURL fileURLWithPath:dir isDirectory:YES] URLByAppendingPathComponent:@"window.log"];
        NSMenu *menu = NSApp.helpMenu;
        [menu addItem:NSMenuItem.separatorItem];
        NSMenuItem *toggle = [menu addItemWithTitle:@"Log Window Changes" action:@selector(toggle:) keyEquivalent:@""];
        toggle.target = logbook;
        toggle.toolTip = @"Save window geometry and band changes locally until you close the receiver.";
        [menu addItemWithTitle:@"Reveal Window Log in Finder" action:@selector(reveal:) keyEquivalent:@""].target = logbook;
    }
}

// Compare the menu command with the subsequent radio state, even when the
// command selects the current band and no state change follows.
void morcego_window_band(int32_t band) {
    if (logbook.file) [logbook record:[NSString stringWithFormat:@"band-command=%d", band + 1]];
}

void morcego_window_mode(int32_t band, BOOL sky) {
    if (logbook.file) [logbook record:sky ? @"mode=sky" : [NSString stringWithFormat:@"band=%d", band + 1]];
}
