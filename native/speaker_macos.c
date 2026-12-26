// Speaker output through Core Audio's Audio Queue. The queue's real-time thread only copies from a
// lock-free ring buffer, so nothing it does can block.
#include <AudioToolbox/AudioToolbox.h>
#include <stdatomic.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>

enum { BUFFERS = 3, CHANNELS = 2, FRAME = CHANNELS * sizeof(float) };

typedef struct {
    AudioQueueRef queue;
    float *ring;              // left and right by turns
    uint64_t size;            // frames, a power of two
    uint64_t prefill;         // frames to gather before playing
    _Atomic uint64_t written; // frames ever put in; only the writer changes it
    _Atomic uint64_t played;  // frames ever taken out; only the callback changes it
    _Atomic uint64_t gaps;    // times the sound ran out
    int playing;              // callback only
} Speaker;

static void fill(void *ctx, AudioQueueRef queue, AudioQueueBufferRef buffer) {
    Speaker *s = ctx;
    float *out = buffer->mAudioData;
    uint64_t want = buffer->mAudioDataBytesCapacity / FRAME;
    uint64_t at = atomic_load_explicit(&s->played, memory_order_relaxed);
    uint64_t have = atomic_load_explicit(&s->written, memory_order_acquire) - at;
    if (!s->playing && have >= s->prefill) s->playing = 1;
    uint64_t n = !s->playing ? 0 : have < want ? have : want;
    for (uint64_t i = 0; i < n; i++) memcpy(out + i * CHANNELS, s->ring + ((at + i) & (s->size - 1)) * CHANNELS, FRAME);
    memset(out + n * CHANNELS, 0, (want - n) * FRAME);
    atomic_store_explicit(&s->played, at + n, memory_order_release);
    if (s->playing && n < want) {
        // Gather a full cushion again instead of stuttering.
        s->playing = 0;
        atomic_fetch_add_explicit(&s->gaps, 1, memory_order_relaxed);
    }
    buffer->mAudioDataByteSize = (UInt32)(want * FRAME);
    AudioQueueEnqueueBuffer(queue, buffer, 0, NULL);
}

void morcego_speaker_close(Speaker *s) {
    if (s->queue) AudioQueueDispose(s->queue, true); // Stops, and waits for the callback.
    free(s->ring);
    free(s);
}

// Starts a stereo output that stays silent until `prefill` frames are queued. `size` must be a power
// of two. Returns 0 or an OSStatus.
int32_t morcego_speaker_open(Speaker **out, uint32_t rate, uint64_t size, uint64_t prefill) {
    Speaker *s = calloc(1, sizeof *s);
    if (!s) return kAudio_MemFullError;
    s->size = size;
    s->prefill = prefill;
    s->ring = calloc(size, FRAME);
    AudioStreamBasicDescription format = {
        .mSampleRate = rate,
        .mFormatID = kAudioFormatLinearPCM,
        .mFormatFlags = kAudioFormatFlagsNativeFloatPacked,
        .mBytesPerPacket = FRAME,
        .mFramesPerPacket = 1,
        .mBytesPerFrame = FRAME,
        .mChannelsPerFrame = CHANNELS,
        .mBitsPerChannel = 32,
    };
    OSStatus e = s->ring ? AudioQueueNewOutput(&format, fill, s, NULL, NULL, 0, &s->queue) : kAudio_MemFullError;
    for (int i = 0; i < BUFFERS && !e; i++) {
        AudioQueueBufferRef buffer;
        e = AudioQueueAllocateBuffer(s->queue, rate / 50 * FRAME, &buffer); // 20 ms
        if (!e) fill(s, s->queue, buffer);
    }
    if (!e) e = AudioQueueStart(s->queue, NULL);
    if (e) {
        morcego_speaker_close(s);
        return e;
    }
    *out = s;
    return 0;
}

// Queues what fits of `samples` floats and returns how many frames that was.
uint64_t morcego_speaker_write(Speaker *s, const float *in, size_t samples) {
    uint64_t n = samples / CHANNELS;
    uint64_t at = atomic_load_explicit(&s->written, memory_order_relaxed);
    uint64_t room = s->size - (at - atomic_load_explicit(&s->played, memory_order_acquire));
    if (n > room) n = room;
    for (uint64_t i = 0; i < n; i++) memcpy(s->ring + ((at + i) & (s->size - 1)) * CHANNELS, in + i * CHANNELS, FRAME);
    atomic_store_explicit(&s->written, at + n, memory_order_release);
    return n;
}

uint64_t morcego_speaker_queued(Speaker *s) {
    return atomic_load_explicit(&s->written, memory_order_relaxed) - atomic_load_explicit(&s->played, memory_order_acquire);
}

uint64_t morcego_speaker_gaps(Speaker *s) {
    return atomic_load_explicit(&s->gaps, memory_order_relaxed);
}
