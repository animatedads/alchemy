// expect DATE_JOINED 6
#import <Foundation/Foundation.h>
#import <objc/runtime.h>

int main(void) { @autoreleasepool {
NSDateFormatter *f = [NSDateFormatter new]; f.dateStyle = NSDateFormatterMediumStyle; f.timeStyle = NSDateFormatterShortStyle; f.timeZone = [NSTimeZone timeZoneForSecondsFromGMT:0]; f.locale = [NSLocale localeWithLocaleIdentifier:@"en_US"]; [f stringFromDate:[NSDate dateWithTimeIntervalSince1970:0]];
} return 0; }
