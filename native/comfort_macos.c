// What the user chose in System Settings.
#include <CoreFoundation/CoreFoundation.h>
#include <objc/message.h>
#include <objc/runtime.h>
#include <stdint.h>
#include <string.h>

// Whether NSWorkspace says so. An older system without the selector reads as off.
static int32_t workspace_flag(const char *name) {
    Class c = objc_getClass("NSWorkspace");
    if (!c) return 0;
    SEL sel = sel_registerName(name);
    if (!class_getInstanceMethod(c, sel)) return 0;
    id workspace = ((id(*)(id, SEL))objc_msgSend)((id)c, sel_registerName("sharedWorkspace"));
    return ((BOOL(*)(id, SEL))objc_msgSend)(workspace, sel) ? 1 : 0;
}

// Whether to reduce motion.
int32_t morcego_reduce_motion(void) { return workspace_flag("accessibilityDisplayShouldReduceMotion"); }

// Whether to raise contrast.
int32_t morcego_increase_contrast(void) { return workspace_flag("accessibilityDisplayShouldIncreaseContrast"); }

// Whether to tell things apart by more than colour.
int32_t morcego_differentiate_without_color(void) { return workspace_flag("accessibilityDisplayShouldDifferentiateWithoutColor"); }

// Whether to make backgrounds solid.
int32_t morcego_reduce_transparency(void) { return workspace_flag("accessibilityDisplayShouldReduceTransparency"); }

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

// FM de-emphasis is 75 us in the Americas and South Korea, and 50 us almost everywhere else.
static int32_t deemphasis_for(const char *country) {
    if (!country || !country[0] || !country[1]) return 50;
    char cc[3] = { country[0], country[1], '\0' };
    for (int i = 0; i < 2; i++) {
        if (cc[i] >= 'a' && cc[i] <= 'z') cc[i] = (char)(cc[i] - 'a' + 'A');
    }
    static const char *const seventy_five[] = {
        "AG", "AI", "AR", "AW", "BB", "BL", "BM", "BO", "BQ", "BR", "BS", "BZ",
        "CA", "CL", "CO", "CR", "CU", "CW", "DM", "DO", "EC", "FK", "GD", "GF",
        "GL", "GP", "GT", "GY", "HN", "HT", "JM", "KN", "KR", "KY", "LC", "MF",
        "MQ", "MS", "MX", "NI", "PA", "PE", "PM", "PR", "PY", "SR", "SV", "SX",
        "TC", "TT", "UM", "US", "UY", "VC", "VE", "VG", "VI",
    };
    for (size_t i = 0; i < sizeof seventy_five / sizeof seventy_five[0]; i++) {
        if (strcmp(cc, seventy_five[i]) == 0) return 75;
    }
    return 50;
}

// The table alone, for tests and for a known country code.
int32_t morcego_deemphasis_for_country(const uint8_t *country, uint64_t len) {
    if (!country || len != 2) return 50;
    char cc[3] = { (char)country[0], (char)country[1], '\0' };
    return deemphasis_for(cc);
}

const char *morcego_region(void) {
    static _Thread_local char cc[8];
    CFLocaleRef locale = CFLocaleCopyCurrent();
    if (!locale) return "";
    CFStringRef country = (CFStringRef)CFLocaleGetValue(locale, kCFLocaleCountryCode);
    bool ok = country && CFGetTypeID(country) == CFStringGetTypeID() &&
        CFStringGetCString(country, cc, sizeof cc, kCFStringEncodingASCII);
    CFRelease(locale);
    return ok ? cc : "";
}
