#import <Foundation/Foundation.h>
int main(void) { @autoreleasepool { NSTimeZone *z = [NSTimeZone timeZoneWithName:@"Europe/London"]; for (int i = 0; i < 3; i++) { double t = (double[]){-14182940, -800000000, 1767225600}[i]; printf("%d\n", (int)[z secondsFromGMTForDate:[NSDate dateWithTimeIntervalSince1970:t]]); } } return 0; }
