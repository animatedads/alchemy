#import <Foundation/Foundation.h>
/* a week plan: calendars, summer time, intervals, formats, a report */
@interface Meeting : NSObject
@property (copy) NSString *what; @property (strong) NSDate *from, *to;
@end
@implementation Meeting
- (NSTimeInterval)length { return [self.to timeIntervalSinceDate:self.from]; }
- (NSComparisonResult)compare:(Meeting *)o { return [self.from compare:o.from]; }
@end
static NSDate *day(NSCalendar *c, NSInteger y, NSInteger m, NSInteger d, NSInteger h, NSInteger mi) { NSDateComponents *k = [NSDateComponents new]; k.year = y; k.month = m; k.day = d; k.hour = h; k.minute = mi; return [c dateFromComponents:k]; }
int main(void) {
  @autoreleasepool {
    NSCalendar *cal = [[NSCalendar alloc] initWithCalendarIdentifier:NSCalendarIdentifierGregorian]; cal.timeZone = [NSTimeZone timeZoneWithName:@"Europe/London"]; cal.locale = [NSLocale localeWithLocaleIdentifier:@"en_GB"];
    NSDateFormatter *f = [NSDateFormatter new]; f.locale = [NSLocale localeWithLocaleIdentifier:@"en_US_POSIX"]; f.calendar = cal; f.timeZone = cal.timeZone; f.dateFormat = @"EEE d MMM yyyy HH:mm ZZZZZ";
    NSDate *a = day(cal, 2026, 3, 28, 12, 0);
    for (int i = 0; i < 3; i++) printf("%s\n", [f stringFromDate:[cal dateByAddingUnit:NSCalendarUnitDay value:i toDate:a options:0]].UTF8String);
    printf("%.0f\n", [[cal dateByAddingUnit:NSCalendarUnitDay value:1 toDate:a options:0] timeIntervalSinceDate:a] / 3600);
    NSMutableArray<Meeting *> *all = [NSMutableArray new];
    NSArray *rows = @[@[@"Review", @2, @14, @0, @90], @[@"Stand-up", @2, @9, @15, @15], @[@"Lunch", @3, @12, @30, @60], @[@"Planning", @2, @15, @0, @45]];
    for (NSArray *r in rows) { Meeting *m = [Meeting new]; m.what = r[0]; m.from = day(cal, 2026, 11, [r[1] integerValue], [r[2] integerValue], [r[3] integerValue]); m.to = [m.from dateByAddingTimeInterval:60 * [r[4] doubleValue]]; [all addObject:m]; }
    [all sortUsingSelector:@selector(compare:)]; f.dateFormat = @"HH:mm";
    NSDate *last = nil; NSDateFormatter *df = [f copy]; df.dateFormat = @"EEEE, d MMMM";
    for (Meeting *m in all) {
      if (!last || ![cal isDate:last inSameDayAsDate:m.from]) printf("%s\n", [df stringFromDate:m.from].UTF8String);
      printf("  %s-%s %s%s\n", [f stringFromDate:m.from].UTF8String, [f stringFromDate:m.to].UTF8String, m.what.UTF8String, last && [m.from compare:last] == NSOrderedAscending ? " (overlaps)" : ""); last = m.to;
    }
    printf("%g h\n", [[all valueForKeyPath:@"@sum.length"] doubleValue] / 3600);
    NSDateComponents *d = [cal components:NSCalendarUnitYear | NSCalendarUnitMonth | NSCalendarUnitDay fromDate:day(cal, 1980, 2, 29, 0, 0) toDate:day(cal, 2026, 12, 26, 0, 0) options:0]; printf("%ld y %ld m %ld d\n", (long)d.year, (long)d.month, (long)d.day);
    printf("%ld %ld %lu\n", (long)[cal component:NSCalendarUnitWeekday fromDate:a], (long)[cal component:NSCalendarUnitWeekOfYear fromDate:a], (unsigned long)[cal rangeOfUnit:NSCalendarUnitDay inUnit:NSCalendarUnitMonth forDate:day(cal, 2028, 2, 1, 0, 0)].length);
    NSDateFormatter *p = [NSDateFormatter new]; p.locale = f.locale; p.dateFormat = @"yyyy-MM-dd'T'HH:mm:ssZ"; NSDate *u = [p dateFromString:@"2026-07-01T10:00:00+0200"]; printf("%.0f %s\n", u.timeIntervalSince1970, [p dateFromString:@"2026-13-01T10:00:00+0200"] ? "?" : "nil");
    NSNumberFormatter *nf = [NSNumberFormatter new]; nf.locale = [NSLocale localeWithLocaleIdentifier:@"en_GB"]; nf.numberStyle = NSNumberFormatterCurrencyStyle; printf("%s %s\n", [nf stringFromNumber:@1234.5].UTF8String, [nf stringFromNumber:@-3].UTF8String);
    NSDate *next = [cal nextDateAfterDate:a matchingHour:9 minute:0 second:0 options:NSCalendarMatchNextTime]; f.dateFormat = @"EEE HH:mm zzz"; printf("%s\n", [f stringFromDate:next].UTF8String);
    NSDateInterval *iv = [[NSDateInterval alloc] initWithStartDate:all[1].from endDate:all[1].to]; NSDateInterval *jv = [[NSDateInterval alloc] initWithStartDate:all[2].from duration:3600]; printf("%.0f %d\n", [iv intersectionWithDateInterval:jv].duration, [iv containsDate:all[0].from]);
    NSDateComponentsFormatter *cf = [NSDateComponentsFormatter new]; cf.unitsStyle = NSDateComponentsFormatterUnitsStyleAbbreviated; cf.allowedUnits = NSCalendarUnitHour | NSCalendarUnitMinute; printf("%s\n", [cf stringFromTimeInterval:[[all valueForKeyPath:@"@sum.length"] doubleValue]].UTF8String);
  }
  return 0;
}
