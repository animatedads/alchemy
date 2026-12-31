#import <Foundation/Foundation.h>
int main(void) {
  @autoreleasepool {
    id all[] = {[[NSAttributedString alloc] initWithString:@"a" attributes:@{@"k": @1}],
      [NSCalendar calendarWithIdentifier:NSCalendarIdentifierGregorian],
      [NSCharacterSet characterSetWithCharactersInString:@"abc"],
      [NSCountedSet setWithObjects:@1, @1, nil],
      [NSDateComponents new],
      [[NSDateInterval alloc] initWithStartDate:[NSDate date] duration:3],
      [NSDecimalNumber decimalNumberWithString:@"1.5"],
      [NSIndexPath indexPathWithIndex:3],
      [NSIndexSet indexSetWithIndex:3],
      [NSLocale localeWithLocaleIdentifier:@"en_GB"],
      [[NSMeasurement alloc] initWithDoubleValue:1 unit:[NSUnitLength meters]],
      [NSMutableIndexSet indexSetWithIndex:3],
      [NSOrderedSet orderedSetWithObjects:@1, @2, nil],
      [NSPersonNameComponents new],
      [NSPredicate predicateWithFormat:@"a > 1"],
      [NSRegularExpression regularExpressionWithPattern:@"a" options:0 error:NULL],
      [NSSortDescriptor sortDescriptorWithKey:@"a" ascending:NO],
      [NSTimeZone timeZoneWithName:@"Europe/London"],
      [NSURL URLWithString:@"http://a/b"],
      [NSURLQueryItem queryItemWithName:@"a" value:@"b"],
      [NSUUID UUID],
      [NSUnitLength meters],
      [NSValue valueWithRange:NSMakeRange(1, 2)]};
    for (int i = 0; i < 23; i++) { id b = [NSKeyedUnarchiver unarchiveObjectWithData:[NSKeyedArchiver archivedDataWithRootObject:all[i]]]; if (![all[i] isEqual:b]) printf("%d differs\n", i); }
    NSError *e = [NSKeyedUnarchiver unarchiveObjectWithData:[NSKeyedArchiver archivedDataWithRootObject:[NSError errorWithDomain:@"d" code:7 userInfo:@{@"k": @"v"}]]]; printf("%s %ld %s\n", e.domain.UTF8String, (long)e.code, [e.userInfo[@"k"] UTF8String]);
    NSDateFormatter *f = [NSDateFormatter new]; f.dateFormat = @"yyyy"; f = [NSKeyedUnarchiver unarchiveObjectWithData:[NSKeyedArchiver archivedDataWithRootObject:f]]; printf("%s\n", f.dateFormat.UTF8String);
    NSError *x = nil; printf("%d", [NSKeyedArchiver archivedDataWithRootObject:f requiringSecureCoding:YES error:&x] == nil); printf(" %d\n", x != nil);
  }
  return 0;
}
