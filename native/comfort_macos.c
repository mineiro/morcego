// Whether the user asked macOS to reduce motion.
#include <objc/message.h>
#include <objc/runtime.h>
#include <stdint.h>

int32_t morcego_reduce_motion(void) {
    Class c = objc_getClass("NSWorkspace");
    if (!c) return 0;
    id workspace = ((id(*)(id, SEL))objc_msgSend)((id)c, sel_registerName("sharedWorkspace"));
    return ((BOOL(*)(id, SEL))objc_msgSend)(workspace, sel_registerName("accessibilityDisplayShouldReduceMotion")) ? 1 : 0;
}
