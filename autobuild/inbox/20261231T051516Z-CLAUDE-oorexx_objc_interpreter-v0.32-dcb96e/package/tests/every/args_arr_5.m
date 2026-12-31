#import <Foundation/Foundation.h>
#include <objc/runtime.h>
/* calls with arguments of the wrong kind, or none: what a program compiled with clang and gnustep-base prints */
static void P(id r) { printf("%s\n", r ? [[r description] UTF8String] : "nil"); }
int main(void) { @autoreleasepool {
  @try { id r = [NSRegularExpression escapedPatternForString:@[@"a", @1]]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSTimeZone *a = (id)[NSTimeZone timeZoneForSecondsFromGMT:0]; id r = [a nextDaylightSavingTimeTransitionAfterDate:@[@"a", @1]]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSTimeZone *a = (id)[NSTimeZone timeZoneForSecondsFromGMT:0]; printf("%lld\n", (long long)[a isEqual:@[@"a", @1]]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSTimeZone timeZoneWithName:@[@"a", @1]]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSLocale *a = (id)[NSLocale localeWithLocaleIdentifier:@"en_US"]; id r = [a objectForKey:@[@"a", @1]]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSLocale localeWithLocaleIdentifier:@[@"a", @1]]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSDateFormatter *a = (id)[[NSDateFormatter alloc] init]; [a setDateFormat:@[@"a", @1]]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSDateFormatter *a = (id)[[NSDateFormatter alloc] init]; id r = [a dateFromString:@[@"a", @1]]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSDateFormatter *a = (id)[[NSDateFormatter alloc] init]; id r = [a stringForObjectValue:@[@"a", @1]]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSDateFormatter localizedStringFromDate:@[@"a", @1] dateStyle:2 timeStyle:2]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSCalendar *a = (id)[NSCalendar calendarWithIdentifier:NSCalendarIdentifierGregorian]; id r = [a components:2 fromDate:@[@"a", @1]]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSCalendar *a = (id)[NSCalendar calendarWithIdentifier:NSCalendarIdentifierGregorian]; [a setTimeZone:@[@"a", @1]]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSCalendar *a = (id)[NSCalendar calendarWithIdentifier:NSCalendarIdentifierGregorian]; id r = [a components:2 fromDate:@[@"a", @1] toDate:@[@"a", @1] options:2]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSCalendar *a = (id)[NSCalendar calendarWithIdentifier:NSCalendarIdentifierGregorian]; printf("%lld\n", (long long)[a ordinalityOfUnit:2 inUnit:2 forDate:@[@"a", @1]]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSCalendar *a = (id)[NSCalendar calendarWithIdentifier:NSCalendarIdentifierGregorian]; [a getEra:NULL year:NULL month:NULL day:NULL fromDate:@[@"a", @1]]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSDateComponents *a = (id)[[NSDateComponents alloc] init]; printf("%lld\n", (long long)[a isEqual:@[@"a", @1]]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSOperation *a = (id)[[NSOperation alloc] init]; [a addDependency:@[@"a", @1]]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSKeyedArchiver *a = (id)[[NSKeyedArchiver alloc] init]; printf("%lld\n", (long long)[a containsValueForKey:@[@"a", @1]]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSKeyedUnarchiver *a = (id)[[NSKeyedUnarchiver alloc] init]; printf("%lld\n", (long long)[a decodeIntegerForKey:@[@"a", @1]]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSKeyedUnarchiver *a = (id)[[NSKeyedUnarchiver alloc] init]; printf("%lld\n", (long long)[a decodeInt64ForKey:@[@"a", @1]]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSKeyedUnarchiver *a = (id)[[NSKeyedUnarchiver alloc] init]; printf("%.6g\n", (double)[a decodeFloatForKey:@[@"a", @1]]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSKeyedUnarchiver *a = (id)[[NSKeyedUnarchiver alloc] init]; printf("%lld\n", (long long)[a containsValueForKey:@[@"a", @1]]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSKeyedUnarchiver *a = (id)[[NSKeyedUnarchiver alloc] init]; [a setClass:Nil forClassName:@[@"a", @1]]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSKeyedUnarchiver unarchivedArrayOfObjectsOfClass:Nil fromData:@[@"a", @1] error:NULL]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSKeyedUnarchiver unarchivedDictionaryWithKeysOfClass:Nil objectsOfClass:Nil fromData:@[@"a", @1] error:NULL]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSMapTable *a = (id)[NSMapTable strongToStrongObjectsMapTable]; id r = [a objectForKey:@[@"a", @1]]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSMapTable *a = (id)[NSMapTable strongToStrongObjectsMapTable]; printf("%lld\n", (long long)[a isEqual:@[@"a", @1]]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSHashTable *a = (id)[NSHashTable weakObjectsHashTable]; id r = [a member:@[@"a", @1]]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSHashTable *a = (id)[NSHashTable weakObjectsHashTable]; printf("%lld\n", (long long)[a isSubsetOfHashTable:@[@"a", @1]]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSURL *a = (id)[NSURL alloc]; id r = [a initFileURLWithPath:@[@"a", @1]]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSURL *a = (id)[NSURL URLWithString:@"http://a.b/c"]; id r = [a URLByAppendingPathComponent:@[@"a", @1] isDirectory:1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSURL *a = (id)[NSURL URLWithString:@"http://a.b/c"]; printf("%lld\n", (long long)[a isEqual:@[@"a", @1]]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSURL *a = (id)[NSURL alloc]; id r = [a initWithScheme:@[@"a", @1] host:@[@"a", @1] path:@[@"a", @1]]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSURL URLWithString:@[@"a", @1] relativeToURL:@[@"a", @1]]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSURL fileURLWithPath:@[@"a", @1] isDirectory:1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSURL fileURLWithPath:@[@"a", @1] relativeToURL:@[@"a", @1]]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSURLComponents *a = (id)[NSURLComponents componentsWithString:@"http://a.b"]; [a setQuery:@[@"a", @1]]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSURLComponents *a = (id)[NSURLComponents componentsWithString:@"http://a.b"]; [a setUser:@[@"a", @1]]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSURLComponents *a = (id)[NSURLComponents componentsWithString:@"http://a.b"]; [a setPercentEncodedQuery:@[@"a", @1]]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSURLComponents componentsWithURL:@[@"a", @1] resolvingAgainstBaseURL:1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSURLQueryItem *a = (id)[NSURLQueryItem queryItemWithName:@"a" value:@"b"]; printf("%lld\n", (long long)[a isEqual:@[@"a", @1]]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSAttributedString *a = (id)[NSAttributedString alloc]; id r = [a initWithString:@[@"a", @1]]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSAttributedString *a = (id)[NSAttributedString alloc]; id r = [a initWithAttributedString:@[@"a", @1]]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSMutableAttributedString *a = (id)[[NSMutableAttributedString alloc] initWithString:@"abc"]; [a addAttributes:@[@"a", @1] range:NSMakeRange(0, 2)]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSMutableAttributedString *a = (id)[[NSMutableAttributedString alloc] initWithString:@"abc"]; [a setAttributes:@[@"a", @1] range:NSMakeRange(0, 2)]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSMutableAttributedString *a = (id)[[NSMutableAttributedString alloc] initWithString:@"abc"]; [a replaceCharactersInRange:NSMakeRange(0, 2) withString:@[@"a", @1]]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSMutableAttributedString *a = (id)[[NSMutableAttributedString alloc] initWithString:@"abc"]; [a insertAttributedString:@[@"a", @1] atIndex:2]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSMutableAttributedString *a = (id)[[NSMutableAttributedString alloc] initWithString:@"abc"]; [a setAttributedString:@[@"a", @1]]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSBundle *a = (id)[NSBundle mainBundle]; id r = [a pathForResource:@[@"a", @1] ofType:@[@"a", @1]]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSBundle *a = (id)[NSBundle mainBundle]; id r = [a localizedStringForKey:@[@"a", @1] value:@[@"a", @1] table:@[@"a", @1]]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSBundle bundleWithPath:@[@"a", @1]]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSISO8601DateFormatter *a = (id)[[NSISO8601DateFormatter alloc] init]; id r = [a dateFromString:@[@"a", @1]]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSISO8601DateFormatter *a = (id)[[NSISO8601DateFormatter alloc] init]; printf("%lld\n", (long long)[a getObjectValue:NULL forString:@[@"a", @1] errorDescription:NULL]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSIndexPath *a = (id)[NSIndexPath indexPathWithIndex:3]; printf("%lld\n", (long long)[a isEqual:@[@"a", @1]]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
} return 0; }
