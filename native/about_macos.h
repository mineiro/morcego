#import <AppKit/AppKit.h>

// Both the window and the menu bar can open About. Only the window owns a Dock tile.
void morcego_about(void);
NSMenu *morcego_icon_menu(void);
void morcego_icon_show(BOOL awake);
