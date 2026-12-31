#import <Foundation/Foundation.h>
int main(void) { @autoreleasepool {
  for (NSString *z in @[@"Pacific/Honolulu", @"Europe/London", @"America/Adak", @"Asia/Calcutta", @"Asia/Tokyo"]) {
    NSTimeZone *tz = [NSTimeZone timeZoneWithName:z];
    NSDate *d = [NSDate dateWithTimeIntervalSince1970:-300000000];
    NSCalendar *c = [[NSCalendar alloc] initWithCalendarIdentifier:NSCalendarIdentifierGregorian]; c.timeZone = tz;
    NSDateComponents *k = [c components:NSCalendarUnitYear|NSCalendarUnitMonth|NSCalendarUnitDay|NSCalendarUnitHour|NSCalendarUnitMinute|NSCalendarUnitSecond fromDate:d];
    printf("%s %ld %ld-%ld-%ld %ld:%ld:%ld %.0f\n", z.UTF8String, (long)[tz secondsFromGMTForDate:d], (long)k.year, (long)k.month, (long)k.day, (long)k.hour, (long)k.minute, (long)k.second, [[c dateFromComponents:k] timeIntervalSince1970]);
    NSDateFormatter *f = [[NSDateFormatter alloc] init]; f.locale = [NSLocale localeWithLocaleIdentifier:@"en_US_POSIX"]; f.timeZone = tz;
    for (NSString *p in @[@"yyyy-MM-dd HH:mm:ss", @"Z", @"ZZZZ", @"ZZZZZ", @"X", @"XX", @"XXX", @"XXXX", @"XXXXX", @"xxx", @"O", @"OOOO", @"zzzz", @"z"]) { f.dateFormat = p; NSString *s = [f stringFromDate:d]; printf("  %s = %s\n", p.UTF8String, s.UTF8String); }
  }
  return 0; } }
