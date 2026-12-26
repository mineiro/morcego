// Room left on the disk that holds a folder.
#include <stdint.h>
#include <string.h>
#include <sys/statvfs.h>

// Bytes this user can still write, or UINT64_MAX if the system won't say. `path` isn't terminated.
uint64_t morcego_disk_free(const uint8_t *path, uint64_t len) {
    char name[4096];
    struct statvfs s;
    if (len >= sizeof name) return UINT64_MAX;
    memcpy(name, path, len);
    name[len] = 0;
    if (statvfs(name, &s) != 0) return UINT64_MAX;
    return (uint64_t)s.f_bavail * s.f_frsize;
}
