// Continuous samples from librtlsdr. Its asynchronous reads run on a thread of their own and only
// copy into a ring buffer, so a slow reader never delays the USB transfers.
#include <errno.h>
#include <pthread.h>
#include <rtl-sdr.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
#include <unistd.h>

enum { TRANSFERS = 16, TRANSFER_BYTES = 32 * 1024 };

typedef struct {
    rtlsdr_dev_t *dev;
    pthread_t thread;
    pthread_mutex_t lock;
    pthread_cond_t changed;
    uint8_t *ring;
    uint64_t size, written, taken, dropped;
    int ended;
} Stream;

static void arrived(unsigned char *buf, uint32_t len, void *ctx) {
    Stream *s = ctx;
    pthread_mutex_lock(&s->lock);
    if (s->size - (s->written - s->taken) < len) {
        s->dropped += len; // Whole transfers only, so I and Q never swap.
    } else {
        uint64_t at = s->written % s->size;
        uint64_t first = s->size - at < len ? s->size - at : len;
        memcpy(s->ring + at, buf, first);
        memcpy(s->ring, buf + first, len - first);
        s->written += len;
    }
    pthread_cond_signal(&s->changed);
    pthread_mutex_unlock(&s->lock);
}

static void *run(void *ctx) {
    Stream *s = ctx;
    rtlsdr_read_async(s->dev, arrived, s, TRANSFERS, TRANSFER_BYTES);
    pthread_mutex_lock(&s->lock);
    s->ended = 1;
    pthread_cond_signal(&s->changed);
    pthread_mutex_unlock(&s->lock);
    return NULL;
}

static void release(Stream *s) {
    pthread_cond_destroy(&s->changed);
    pthread_mutex_destroy(&s->lock);
    free(s->ring);
    free(s);
}

// Starts streaming with room for `size` bytes, which must be even. Returns 0 or an errno value.
int32_t morcego_stream_start(Stream **out, rtlsdr_dev_t *dev, uint64_t size) {
    Stream *s = calloc(1, sizeof *s);
    if (!s) return ENOMEM;
    s->dev = dev;
    s->size = size;
    s->ring = malloc(size);
    pthread_mutex_init(&s->lock, NULL);
    pthread_cond_init(&s->changed, NULL);
    int e = s->ring ? pthread_create(&s->thread, NULL, run, s) : ENOMEM;
    if (e) {
        release(s);
        return e;
    }
    *out = s;
    return 0;
}

// Takes up to `n` bytes, waiting up to `wait_ms` for the first. Returns how many, 0 if none came,
// or -1 once the stream has ended and nothing is left.
int64_t morcego_stream_take(Stream *s, uint8_t *into, size_t n, uint32_t wait_ms) {
    struct timespec until;
    clock_gettime(CLOCK_REALTIME, &until);
    uint64_t ns = (uint64_t)until.tv_nsec + (uint64_t)wait_ms * 1000000;
    until.tv_sec += (time_t)(ns / 1000000000);
    until.tv_nsec = (long)(ns % 1000000000);

    pthread_mutex_lock(&s->lock);
    while (s->written == s->taken && !s->ended) {
        if (pthread_cond_timedwait(&s->changed, &s->lock, &until) == ETIMEDOUT) break;
    }
    uint64_t have = s->written - s->taken;
    int64_t result = have == 0 && s->ended ? -1 : (int64_t)(have < n ? have : n);
    if (result > 0) {
        uint64_t at = s->taken % s->size;
        uint64_t first = s->size - at < (uint64_t)result ? s->size - at : (uint64_t)result;
        memcpy(into, s->ring + at, first);
        memcpy(into + first, s->ring, (uint64_t)result - first);
        s->taken += (uint64_t)result;
    }
    pthread_mutex_unlock(&s->lock);
    return result;
}

// Bytes lost because the reader fell behind.
uint64_t morcego_stream_dropped(Stream *s) {
    pthread_mutex_lock(&s->lock);
    uint64_t n = s->dropped;
    pthread_mutex_unlock(&s->lock);
    return n;
}

void morcego_stream_stop(Stream *s) {
    // librtlsdr ignores a cancel that arrives before its loop is running, so ask until it ends.
    for (;;) {
        pthread_mutex_lock(&s->lock);
        int ended = s->ended;
        pthread_mutex_unlock(&s->lock);
        if (ended) break;
        rtlsdr_cancel_async(s->dev);
        usleep(1000);
    }
    pthread_join(s->thread, NULL);
    release(s);
}
