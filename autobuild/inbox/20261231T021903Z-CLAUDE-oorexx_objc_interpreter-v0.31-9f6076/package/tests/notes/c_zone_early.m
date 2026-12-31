// expect ZONE_EARLY 6
#import <Foundation/Foundation.h>
#import <objc/runtime.h>

int main(void) { @autoreleasepool {
[[NSTimeZone timeZoneWithName:@"Europe/London"] secondsFromGMTForDate:[NSDate dateWithTimeIntervalSince1970:-3000000000.0]];
} return 0; }
