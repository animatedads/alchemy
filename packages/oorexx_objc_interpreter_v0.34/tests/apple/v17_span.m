#import <Foundation/Foundation.h>
/* Apple's own examples for NSDateComponentsFormatter, and what follows from them */
static NSDateComponentsFormatter *f(NSDateComponentsFormatterUnitsStyle s, NSCalendarUnit u) { NSDateComponentsFormatter *x = [[NSDateComponentsFormatter alloc] init]; x.unitsStyle = s; x.allowedUnits = u; return x; }
#define DHMS (NSCalendarUnitDay | NSCalendarUnitHour | NSCalendarUnitMinute | NSCalendarUnitSecond)
#define HMS (NSCalendarUnitHour | NSCalendarUnitMinute | NSCalendarUnitSecond)
static void say(NSString *s) { printf("%s\n", s ? s.UTF8String : "nil"); }
int main(void) {
  @autoreleasepool {
    for (int s = 0; s <= 5; s++) say([f(s, HMS) stringFromTimeInterval:9 * 3600 + 41 * 60 + 30]);
    NSDateComponentsFormatter *a = f(NSDateComponentsFormatterUnitsStyleFull, NSCalendarUnitMinute);
    a.includesApproximationPhrase = YES; a.includesTimeRemainingPhrase = YES; say([a stringFromTimeInterval:300]);
    say([f(0, HMS) stringFromTimeInterval:3610]); say([f(1, DHMS) stringFromTimeInterval:3610]);
    a = f(1, DHMS); a.zeroFormattingBehavior = NSDateComponentsFormatterZeroFormattingBehaviorDropLeading; say([a stringFromTimeInterval:600]);
    a.zeroFormattingBehavior = NSDateComponentsFormatterZeroFormattingBehaviorDropMiddle; say([a stringFromTimeInterval:3605]);
    a.zeroFormattingBehavior = NSDateComponentsFormatterZeroFormattingBehaviorDropTrailing; say([a stringFromTimeInterval:3600]);
    a.zeroFormattingBehavior = NSDateComponentsFormatterZeroFormattingBehaviorDropAll; say([a stringFromTimeInterval:3600]);
    a.zeroFormattingBehavior = NSDateComponentsFormatterZeroFormattingBehaviorPad; say([a stringFromTimeInterval:3600]); a.unitsStyle = 0; say([a stringFromTimeInterval:3600]);
    a = f(1, HMS); a.zeroFormattingBehavior = NSDateComponentsFormatterZeroFormattingBehaviorNone; say([a stringFromTimeInterval:3610]);
    double t[] = {0, 1, 10, 100, 600, 10450, 100844};
    for (int i = 0; i < 7; i++) say([[NSDateComponentsFormatter new] stringFromTimeInterval:t[i]]);
    for (int i = 0; i < 7; i++) if (i != 1 && i != 2) say([f(4, NSCalendarUnitHour | NSCalendarUnitMinute) stringFromTimeInterval:t[i]]);
    a = f(0, NSCalendarUnitMinute | NSCalendarUnitSecond); a.zeroFormattingBehavior = NSDateComponentsFormatterZeroFormattingBehaviorPad; say([a stringFromTimeInterval:65]);
    NSDateComponents *c = [NSDateComponents new]; c.minute = 90; say([f(1, HMS) stringFromDateComponents:c]); say([NSDateComponentsFormatter localizedStringFromDateComponents:c unitsStyle:NSDateComponentsFormatterUnitsStyleFull]);
    NSDate *d = [NSDate dateWithTimeIntervalSinceReferenceDate:0]; say([f(3, NSCalendarUnitYear | NSCalendarUnitMonth | NSCalendarUnitDay) stringFromDate:d toDate:[d dateByAddingTimeInterval:86400 * 400]]);
    say([f(1, HMS) stringFromTimeInterval:-90]);
    @try { [f(1, NSCalendarUnitWeekday) stringFromTimeInterval:5]; } @catch (NSException *e) { say(e.name); }
  }
  return 0;
}
