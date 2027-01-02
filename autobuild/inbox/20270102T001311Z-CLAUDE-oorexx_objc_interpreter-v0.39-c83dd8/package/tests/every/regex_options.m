#import <Foundation/Foundation.h>
int main(void) {
  @autoreleasepool {
    NSString *p[] = {@"^b", @"B", @"a.c", @"a b # x", @"[a-z]+$", @"b\\b"}; NSString *s = @"abc\nb c\nABC a\nc ab"; for (int i = 0; i < 6; i++) for (int o = 0; o < 128; o++) { if (o & ~0x1f) continue; NSError *e = nil; NSRegularExpression *r = [NSRegularExpression regularExpressionWithPattern:p[i] options:o error:&e]; printf("%lu ", r ? (unsigned long)[r numberOfMatchesInString:s options:0 range:NSMakeRange(0, s.length)] : 99); if (o == 31) printf("\n"); }
    NSRegularExpression *r = [NSRegularExpression regularExpressionWithPattern:@"^b|\\bb|b$|c" options:0 error:NULL]; for (int o = 0; o < 32; o += 4) printf("%lu ", (unsigned long)[r numberOfMatchesInString:@"abc bb cb" options:o range:NSMakeRange(1, 6)]); printf("\n");
    NSCalendar *c = [[NSCalendar alloc] initWithCalendarIdentifier:NSCalendarIdentifierGregorian]; c.timeZone = [NSTimeZone timeZoneForSecondsFromGMT:0]; NSDateFormatter *f = [NSDateFormatter new]; f.locale = [NSLocale localeWithLocaleIdentifier:@"en_US_POSIX"]; f.timeZone = c.timeZone; f.dateFormat = @"yyyy-MM-dd HH:mm:ss"; NSDate *d = [f dateFromString:@"2026-11-28 22:50:40"];
    for (int o = 0; o < 2; o++) for (int k = 0; k < 6; k++) { NSDateComponents *q = [NSDateComponents new]; if (k == 0) q.month = 3; if (k == 1) q.day = 5; if (k == 2) q.hour = 4; if (k == 3) q.minute = 15; if (k == 4) q.second = -45; if (k == 5) { q.year = 1; q.month = 14; q.day = 31; q.hour = 25; } printf("%s | ", [f stringFromDate:[c dateByAddingComponents:q toDate:d options:o]].UTF8String); if (k == 5) printf("\n"); }
  }
  return 0;
}
