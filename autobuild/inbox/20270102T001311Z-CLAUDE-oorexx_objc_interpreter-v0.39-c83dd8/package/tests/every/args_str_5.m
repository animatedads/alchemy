#import <Foundation/Foundation.h>
#include <objc/runtime.h>
/* calls with arguments of the wrong kind, or none: what a program compiled with clang and gnustep-base prints */
static void P(id r) { printf("%s\n", r ? [[r description] UTF8String] : "nil"); }
int main(void) { @autoreleasepool {
  @try { id r = [NSFileHandle fileHandleForUpdatingURL:@"b" error:NULL]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSScanner *a = (id)[NSScanner scannerWithString:@"12 ab"]; printf("%lld\n", (long long)[a scanString:@"b" intoString:NULL]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSScanner *a = (id)[NSScanner scannerWithString:@"12 ab"]; printf("%lld\n", (long long)[a scanCharactersFromSet:@"b" intoString:NULL]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSRegularExpression escapedPatternForString:@"b"]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSTimeZone *a = (id)[NSTimeZone timeZoneForSecondsFromGMT:0]; id r = [a nextDaylightSavingTimeTransitionAfterDate:@"b"]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSTimeZone *a = (id)[NSTimeZone timeZoneForSecondsFromGMT:0]; printf("%lld\n", (long long)[a isEqual:@"b"]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSTimeZone timeZoneWithName:@"b"]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSDateFormatter *a = (id)[[NSDateFormatter alloc] init]; id r = [a dateFromString:@"b"]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSDateFormatter *a = (id)[[NSDateFormatter alloc] init]; id r = [a stringForObjectValue:@"b"]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSDateFormatter localizedStringFromDate:@"b" dateStyle:1 timeStyle:1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSCalendar *a = (id)[NSCalendar calendarWithIdentifier:NSCalendarIdentifierGregorian]; id r = [a components:1 fromDate:@"b"]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSCalendar *a = (id)[NSCalendar calendarWithIdentifier:NSCalendarIdentifierGregorian]; [a setTimeZone:@"b"]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSCalendar *a = (id)[NSCalendar calendarWithIdentifier:NSCalendarIdentifierGregorian]; id r = [a components:1 fromDate:@"b" toDate:@"b" options:1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSCalendar *a = (id)[NSCalendar calendarWithIdentifier:NSCalendarIdentifierGregorian]; printf("%lld\n", (long long)[a ordinalityOfUnit:1 inUnit:1 forDate:@"b"]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSCalendar *a = (id)[NSCalendar calendarWithIdentifier:NSCalendarIdentifierGregorian]; [a getEra:NULL year:NULL month:NULL day:NULL fromDate:@"b"]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSDateComponents *a = (id)[[NSDateComponents alloc] init]; printf("%lld\n", (long long)[a isEqual:@"b"]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSOperation *a = (id)[[NSOperation alloc] init]; [a addDependency:@"b"]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { [NSKeyedArchiver setClassName:@"b" forClass:Nil]; puts("void"); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSKeyedUnarchiver unarchivedArrayOfObjectsOfClass:Nil fromData:@"b" error:NULL]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSKeyedUnarchiver unarchivedDictionaryWithKeysOfClass:Nil objectsOfClass:Nil fromData:@"b" error:NULL]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { Class r = [NSKeyedUnarchiver classForClassName:@"b"]; printf("%s\n", r ? class_getName(r) : "Nil"); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSMapTable *a = (id)[NSMapTable strongToStrongObjectsMapTable]; id r = [a objectForKey:@"b"]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSHashTable *a = (id)[NSHashTable weakObjectsHashTable]; id r = [a member:@"b"]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSHashTable *a = (id)[NSHashTable weakObjectsHashTable]; [a unionHashTable:@"b"]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSHashTable *a = (id)[NSHashTable weakObjectsHashTable]; printf("%lld\n", (long long)[a isSubsetOfHashTable:@"b"]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSURL *a = (id)[NSURL URLWithString:@"http://a.b/c"]; id r = [a URLByAppendingPathComponent:@"b" isDirectory:1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSURL *a = (id)[NSURL URLWithString:@"http://a.b/c"]; printf("%lld\n", (long long)[a isEqual:@"b"]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSURLComponents componentsWithURL:@"b" resolvingAgainstBaseURL:1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSURLQueryItem *a = (id)[NSURLQueryItem queryItemWithName:@"a" value:@"b"]; printf("%lld\n", (long long)[a isEqual:@"b"]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSAttributedString *a = (id)[[NSAttributedString alloc] initWithString:@"abc"]; id r = [a attribute:@"b" atIndex:1 effectiveRange:NULL]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSMutableAttributedString *a = (id)[[NSMutableAttributedString alloc] initWithString:@"abc"]; [a addAttributes:@"b" range:NSMakeRange(1, 1)]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSMutableAttributedString *a = (id)[[NSMutableAttributedString alloc] initWithString:@"abc"]; [a setAttributes:@"b" range:NSMakeRange(1, 1)]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSMutableAttributedString *a = (id)[[NSMutableAttributedString alloc] initWithString:@"abc"]; [a insertAttributedString:@"b" atIndex:1]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSMutableAttributedString *a = (id)[[NSMutableAttributedString alloc] initWithString:@"abc"]; [a setAttributedString:@"b"]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSBundle *a = (id)[NSBundle mainBundle]; id r = [a pathForResource:@"b" ofType:@"b"]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSBundle *a = (id)[NSBundle mainBundle]; id r = [a localizedStringForKey:@"b" value:@"b" table:@"b"]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSBundle bundleWithPath:@"b"]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSISO8601DateFormatter *a = (id)[[NSISO8601DateFormatter alloc] init]; id r = [a dateFromString:@"b"]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSIndexPath *a = (id)[NSIndexPath indexPathWithIndex:3]; printf("%lld\n", (long long)[a isEqual:@"b"]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
} return 0; }
