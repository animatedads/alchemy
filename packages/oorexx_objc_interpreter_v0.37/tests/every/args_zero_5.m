#import <Foundation/Foundation.h>
#include <objc/runtime.h>
/* calls with arguments of the wrong kind, or none: what a program compiled with clang and gnustep-base prints */
static void P(id r) { printf("%s\n", r ? [[r description] UTF8String] : "nil"); }
int main(void) { @autoreleasepool {
  @try { NSDecimalNumber *a = (id)[NSDecimalNumber alloc]; id r = [a initWithMantissa:0 exponent:0 isNegative:0]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSDecimalNumber *a = (id)[NSDecimalNumber decimalNumberWithString:@"1.5"]; id r = [a decimalNumberByRaisingToPower:0 withBehavior:nil]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSDecimalNumber *a = (id)[NSDecimalNumber decimalNumberWithString:@"1.5"]; id r = [a decimalNumberByMultiplyingByPowerOf10:0 withBehavior:nil]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSDecimalNumber *a = (id)[NSDecimalNumber decimalNumberWithString:@"1.5"]; id r = [a descriptionWithLocale:nil]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSDecimalNumber numberWithDouble:0]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSDecimalNumber numberWithInt:0]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSDecimalNumber numberWithLong:0]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSDecimalNumber numberWithUnsignedInteger:0]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSDecimalNumber numberWithBool:0]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSFileHandle fileHandleForWritingAtPath:nil]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSFileHandle fileHandleForReadingFromURL:nil error:NULL]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSFileHandle fileHandleForUpdatingURL:nil error:NULL]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSScanner *a = (id)[NSScanner scannerWithString:@"12 ab"]; printf("%lld\n", (long long)[a scanInteger:NULL]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSScanner *a = (id)[NSScanner scannerWithString:@"12 ab"]; printf("%lld\n", (long long)[a scanDouble:NULL]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSScanner *a = (id)[NSScanner scannerWithString:@"12 ab"]; printf("%lld\n", (long long)[a scanString:nil intoString:NULL]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSScanner *a = (id)[NSScanner scannerWithString:@"12 ab"]; printf("%lld\n", (long long)[a scanDecimal:NULL]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSTimeZone *a = (id)[NSTimeZone timeZoneForSecondsFromGMT:0]; printf("%lld\n", (long long)[a isEqual:nil]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { [NSTimeZone setDefaultTimeZone:nil]; puts("void"); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSDateFormatter *a = (id)[[NSDateFormatter alloc] init]; id r = [a dateFromString:nil]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSDateFormatter *a = (id)[[NSDateFormatter alloc] init]; id r = [a stringForObjectValue:nil]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { [NSDateFormatter setDefaultFormatterBehavior:0]; puts("void"); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSDateComponents *a = (id)[[NSDateComponents alloc] init]; printf("%lld\n", (long long)[a isValidDateInCalendar:nil]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSDateComponents *a = (id)[[NSDateComponents alloc] init]; printf("%lld\n", (long long)[a isEqual:nil]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { [NSKeyedArchiver setClassName:nil forClass:Nil]; puts("void"); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSKeyedUnarchiver unarchiveObjectWithData:nil]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSMapTable *a = (id)[NSMapTable strongToStrongObjectsMapTable]; id r = [a objectForKey:nil]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSMapTable *a = (id)[NSMapTable strongToStrongObjectsMapTable]; printf("%lld\n", (long long)[a isEqual:nil]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSHashTable *a = (id)[NSHashTable weakObjectsHashTable]; id r = [a member:nil]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSHashTable *a = (id)[NSHashTable weakObjectsHashTable]; printf("%lld\n", (long long)[a isSubsetOfHashTable:nil]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSURL *a = (id)[NSURL URLWithString:@"http://a.b/c"]; printf("%lld\n", (long long)[a isEqual:nil]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSURL *a = (id)[NSURL URLWithString:@"http://a.b/c"]; id r = [a copyWithZone:NULL]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSURL fileURLWithPath:nil isDirectory:0]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSURL fileURLWithPath:nil relativeToURL:nil]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSURLQueryItem *a = (id)[NSURLQueryItem queryItemWithName:@"a" value:@"b"]; printf("%lld\n", (long long)[a isEqual:nil]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSAttributedString *a = (id)[NSAttributedString alloc]; id r = [a initWithString:nil]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSAttributedString *a = (id)[[NSAttributedString alloc] initWithString:@"abc"]; printf("%lld\n", (long long)[a isEqualToAttributedString:nil]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSBundle *a = (id)[NSBundle mainBundle]; id r = [a pathForResource:nil ofType:nil]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSBundle bundleWithPath:nil]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSISO8601DateFormatter *a = (id)[[NSISO8601DateFormatter alloc] init]; id r = [a dateFromString:nil]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSIndexPath *a = (id)[NSIndexPath indexPathWithIndex:3]; printf("%lld\n", (long long)[a isEqual:nil]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
} return 0; }
