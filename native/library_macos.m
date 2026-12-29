// The Library's macOS errands: reveal in Finder, open a WAV in its player, and move files to the Trash.
#import <AppKit/AppKit.h>
#include <stdint.h>
#include <string.h>

static NSString *morcego_path(const uint8_t *path, uint64_t len) {
    if (path == NULL || len == 0 || len > 4096 || memchr(path, 0, len) != NULL) return nil;
    return [[NSString alloc] initWithBytes:path length:len encoding:NSUTF8StringEncoding];
}

// Shows the file selected in a Finder window.
int morcego_reveal_in_finder(const uint8_t *path, uint64_t len) {
    @autoreleasepool {
        NSString *name = morcego_path(path, len);
        if (name == nil) return 0;
        NSURL *url = [NSURL fileURLWithPath:name];
        if (![[NSFileManager defaultManager] fileExistsAtPath:name]) return 0;
        [[NSWorkspace sharedWorkspace] activateFileViewerSelectingURLs:@[url]];
        return 1;
    }
}

// Opens the file with its default macOS application (Audio player for WAV).
int morcego_open_file(const uint8_t *path, uint64_t len) {
    @autoreleasepool {
        NSString *name = morcego_path(path, len);
        if (name == nil) return 0;
        if (![[NSFileManager defaultManager] fileExistsAtPath:name]) return 0;
        return [[NSWorkspace sharedWorkspace] openURL:[NSURL fileURLWithPath:name]] ? 1 : 0;
    }
}

// Check both files before touching either. Finder has no atomic trash operation
// for a pair, so put the samples back if the metadata move fails.
int morcego_trash_file(const uint8_t *path, uint64_t len, const uint8_t *companion, uint64_t companionLen) {
    @autoreleasepool {
        NSString *name = morcego_path(path, len);
        if (name == nil) return 0;
        NSFileManager *fm = [NSFileManager defaultManager];
        if (![[fm attributesOfItemAtPath:name error:nil].fileType isEqualToString:NSFileTypeRegular]) return 0;
        NSURL *file = [NSURL fileURLWithPath:name];
        if (!companionLen) return [fm trashItemAtURL:file resultingItemURL:NULL error:nil];
        NSString *meta = morcego_path(companion, companionLen);
        if (!meta || ![name hasSuffix:@".sigmf-data"] ||
            ![meta isEqualToString:[name.stringByDeletingPathExtension stringByAppendingPathExtension:@"sigmf-meta"]] ||
            ![[fm attributesOfItemAtPath:meta error:nil].fileType isEqualToString:NSFileTypeRegular]) return 0;
        NSURL *trashed = nil;
        if (![fm trashItemAtURL:file resultingItemURL:&trashed error:nil]) return 0;
        if ([fm trashItemAtURL:[NSURL fileURLWithPath:meta] resultingItemURL:NULL error:nil]) return 1;
        if (trashed) [fm moveItemAtURL:trashed toURL:file error:nil];
        return 0;
    }
}
