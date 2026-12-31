// expect WEEK_YEAR 6
#import <Foundation/Foundation.h>
#import <objc/runtime.h>

int main(void) { @autoreleasepool {
NSDateFormatter *f = [NSDateFormatter new]; f.locale = [NSLocale localeWithLocaleIdentifier:@"en_US"]; f.timeZone = [NSTimeZone timeZoneForSecondsFromGMT:0]; f.dateFormat = @"YYYY-MM-dd"; [f stringFromDate:[NSDate dateWithTimeIntervalSince1970:1798502400]];
} return 0; }
