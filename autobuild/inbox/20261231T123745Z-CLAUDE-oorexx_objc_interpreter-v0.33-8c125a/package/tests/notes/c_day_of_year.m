// expect DAY_OF_YEAR 6
#import <Foundation/Foundation.h>
#import <objc/runtime.h>

int main(void) { @autoreleasepool {
NSDateFormatter *f = [NSDateFormatter new]; f.dateFormat = @"yyyy-MM-DD"; f.timeZone = [NSTimeZone timeZoneForSecondsFromGMT:0]; [f stringFromDate:[NSDate dateWithTimeIntervalSince1970:86400 * 40]];
} return 0; }
