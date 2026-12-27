// The "Open at Login" menu item, for both menus.
#import <AppKit/AppKit.h>

void morcego_login_flip(void);
// Nil outside of Morcego.app.
NSMenuItem *morcego_login_item(id target, SEL action);
// Ticks it as the Mac has it now.
void morcego_login_mark(NSMenuItem *item);
