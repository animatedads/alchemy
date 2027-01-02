// expect TIME_SKIPPED 6
#import <Foundation/Foundation.h>
#import <objc/runtime.h>

int main(void) { @autoreleasepool {
NSCalendar *c = [NSCalendar calendarWithIdentifier:NSCalendarIdentifierGregorian]; c.timeZone = [NSTimeZone timeZoneWithName:@"Europe/London"]; NSDateComponents *k = [NSDateComponents new]; k.year = 2026; k.month = 3; k.day = 29; k.hour = 1; k.minute = 30; [c dateFromComponents:k];
} return 0; }
