// What the user chose in System Settings.
#include <CoreFoundation/CoreFoundation.h>
#include <objc/message.h>
#include <objc/runtime.h>
#include <stdint.h>

// Whether to reduce motion.
int32_t morcego_reduce_motion(void) {
    Class c = objc_getClass("NSWorkspace");
    if (!c) return 0;
    id workspace = ((id(*)(id, SEL))objc_msgSend)((id)c, sel_registerName("sharedWorkspace"));
    return ((BOOL(*)(id, SEL))objc_msgSend)(workspace, sel_registerName("accessibilityDisplayShouldReduceMotion")) ? 1 : 0;
}

static int32_t part(id color, const char *name) {
    double v = ((double(*)(id, SEL))objc_msgSend)(color, sel_registerName(name));
    return v <= 0 ? 0 : v >= 1 ? 255 : (int32_t)(v * 255 + 0.5);
}

// The accent colour as 0xRRGGBB, or -1 for Multicolour, where each app uses its own.
int32_t morcego_accent(void) {
    CFPropertyListRef picked = CFPreferencesCopyAppValue(CFSTR("AppleAccentColor"), kCFPreferencesAnyApplication);
    if (!picked) return -1;
    CFRelease(picked);
    id color = ((id(*)(id, SEL))objc_msgSend)((id)objc_getClass("NSColor"), sel_registerName("controlAccentColor"));
    id space = ((id(*)(id, SEL))objc_msgSend)((id)objc_getClass("NSColorSpace"), sel_registerName("sRGBColorSpace"));
    if (!color || !space) return -1;
    color = ((id(*)(id, SEL, id))objc_msgSend)(color, sel_registerName("colorUsingColorSpace:"), space);
    if (!color) return -1;
    return part(color, "redComponent") << 16 | part(color, "greenComponent") << 8 | part(color, "blueComponent");
}

// Whether the system is in dark mode now. With automatic switching it changes during the day.
int32_t morcego_dark(void) {
    CFPropertyListRef style = CFPreferencesCopyAppValue(CFSTR("AppleInterfaceStyle"), kCFPreferencesAnyApplication);
    if (!style) return 0;
    int32_t dark = CFEqual(style, CFSTR("Dark"));
    CFRelease(style);
    return dark;
}
