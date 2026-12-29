#import <AppKit/AppKit.h>

// Called on the main thread. The receiver keeps polling while a sheet is up.
void morcego_settings_sync(int32_t show, int32_t theme, int32_t keys, int32_t tap,
                           int32_t title, int32_t fine, int32_t us, int32_t access);
const char *morcego_settings_choice(void);
int32_t morcego_recording_sheet(uint64_t host, int32_t ask, int32_t taping, int32_t keeping, int32_t theme);
BOOL morcego_close_sheet(void);
int32_t morcego_dialog_snapshot(const uint8_t *path, uint64_t len);
