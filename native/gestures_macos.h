#import <AppKit/AppKit.h>

// Local to the receiver. See gestures.blood for the HostEvent payload.
enum { MorcegoPinch = 0x4D01, MorcegoSmartZoom, MorcegoContext };
void morcego_gestures(uint64_t host);
void morcego_grabbing(uint64_t host, int32_t down);
int32_t morcego_context(uint64_t host, float x, float y, const uint8_t *labels, uint64_t length);
