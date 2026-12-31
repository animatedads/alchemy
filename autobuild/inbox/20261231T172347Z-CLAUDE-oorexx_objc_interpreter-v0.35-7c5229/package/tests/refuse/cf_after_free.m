// expect USE_AFTER_FREE 3
#import <Foundation/Foundation.h>
int main(void) { @autoreleasepool { CFStringRef a = CFStringCreateWithCString(NULL, "leak", kCFStringEncodingUTF8); printf("%ld\n", (long)CFStringGetLength(a)); CFMutableArrayRef m = CFArrayCreateMutable(NULL, 0, &kCFTypeArrayCallBacks); CFRelease(m); CFArrayGetCount(m); } return 0; }
