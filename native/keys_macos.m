// The Mac's media keys, and what it says is playing, in Control Centre and on the lock screen.
#import <AppKit/AppKit.h>
#import <MediaPlayer/MediaPlayer.h>
#include <stdint.h>

// The same numbers as in keys.blood.
enum { NOTHING = 0, PLAY = 1, PAUSE = 2, TOGGLE = 3, NEXT = 4, PREVIOUS = 5 };

static int32_t asked;

static void obey(MPRemoteCommand *command, int32_t what) {
    command.enabled = YES;
    [command addTargetWithHandler:^MPRemoteCommandHandlerStatus(MPRemoteCommandEvent *event) {
        dispatch_async(dispatch_get_main_queue(), ^{ asked = what; });
        return MPRemoteCommandHandlerStatusSuccess;
    }];
}

void morcego_keys_open(void) {
    @autoreleasepool {
        MPRemoteCommandCenter *center = MPRemoteCommandCenter.sharedCommandCenter;
        obey(center.playCommand, PLAY);
        obey(center.pauseCommand, PAUSE);
        obey(center.togglePlayPauseCommand, TOGGLE);
        obey(center.nextTrackCommand, NEXT);
        obey(center.previousTrackCommand, PREVIOUS);
    }
}

static NSString *text(const uint8_t *bytes, uint64_t len) {
    return [[NSString alloc] initWithBytes:bytes length:len encoding:NSUTF8StringEncoding] ?: @"";
}

void morcego_keys_show(const uint8_t *title, uint64_t title_len, const uint8_t *by, uint64_t by_len, int32_t playing) {
    @autoreleasepool {
        static MPMediaItemArtwork *art;
        if (!art) {
            NSImage *icon = [NSApp.applicationIconImage copy];
            if (icon) art = [[MPMediaItemArtwork alloc] initWithBoundsSize:NSMakeSize(512, 512) requestHandler:^NSImage *(CGSize size) { return icon; }];
        }
        NSMutableDictionary *info = [@{
            MPMediaItemPropertyTitle : text(title, title_len),
            MPMediaItemPropertyArtist : text(by, by_len),
            MPNowPlayingInfoPropertyMediaType : @(MPNowPlayingInfoMediaTypeAudio),
            MPNowPlayingInfoPropertyIsLiveStream : @YES,
            MPNowPlayingInfoPropertyPlaybackRate : @(playing ? 1.0 : 0.0),
        } mutableCopy];
        if (art) info[MPMediaItemPropertyArtwork] = art;
        MPNowPlayingInfoCenter *center = MPNowPlayingInfoCenter.defaultCenter;
        center.nowPlayingInfo = info;
        center.playbackState = playing ? MPNowPlayingPlaybackStatePlaying : MPNowPlayingPlaybackStatePaused;
    }
}

void morcego_keys_clear(void) {
    @autoreleasepool {
        MPNowPlayingInfoCenter *center = MPNowPlayingInfoCenter.defaultCenter;
        center.nowPlayingInfo = nil;
        center.playbackState = MPNowPlayingPlaybackStateStopped;
    }
}

// What was asked for since the last look.
int32_t morcego_keys_asked(void) {
    int32_t what = asked;
    asked = NOTHING;
    return what;
}
