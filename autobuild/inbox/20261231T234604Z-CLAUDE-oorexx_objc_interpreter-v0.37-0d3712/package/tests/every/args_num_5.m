#import <Foundation/Foundation.h>
#include <objc/runtime.h>
/* calls with arguments of the wrong kind, or none: what a program compiled with clang and gnustep-base prints */
static void P(id r) { printf("%s\n", r ? [[r description] UTF8String] : "nil"); }
int main(void) { @autoreleasepool {
  @try { NSData *a = (id)[NSData alloc]; id r = [a initWithContentsOfURL:@1 options:1 error:NULL]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSData dataWithData:@1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSData dataWithContentsOfFile:@1 options:1 error:NULL]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSData dataWithContentsOfURL:@1 options:1 error:NULL]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSMutableData *a = (id)[NSMutableData dataWithLength:3]; [a setData:@1]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSDate *a = (id)[NSDate dateWithTimeIntervalSince1970:0]; printf("%lld\n", (long long)[a compare:@1]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSDate *a = (id)[NSDate dateWithTimeIntervalSince1970:0]; printf("%lld\n", (long long)[a isEqualToDate:@1]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSDate *a = (id)[NSDate dateWithTimeIntervalSince1970:0]; id r = [a laterDate:@1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSDate *a = (id)[NSDate alloc]; id r = [a initWithTimeInterval:1 sinceDate:@1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSDate dateWithTimeInterval:1 sinceDate:@1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSSortDescriptor *a = (id)[NSSortDescriptor sortDescriptorWithKey:@"a" ascending:YES]; printf("%lld\n", (long long)[a isEqual:@1]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSPredicate *a = (id)[NSPredicate predicateWithFormat:@"self = 1"]; printf("%lld\n", (long long)[a evaluateWithObject:@1]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSPredicate *a = (id)[NSPredicate predicateWithFormat:@"self = 1"]; printf("%lld\n", (long long)[a evaluateWithObject:@1 substitutionVariables:@1]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSPredicate predicateWithFormat:@1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSRunLoop *a = (id)[NSRunLoop currentRunLoop]; [a addTimer:@1 forMode:@1]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSRunLoop *a = (id)[NSRunLoop currentRunLoop]; [a performSelector:NULL target:@1 argument:@1 order:1 modes:@1]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSOperationQueue *a = (id)[[NSOperationQueue alloc] init]; [a addOperation:@1]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSCountedSet *a = (id)[NSCountedSet alloc]; id r = [a initWithArray:@1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSOrderedSet *a = (id)[NSOrderedSet orderedSetWithObject:@1]; printf("%lld\n", (long long)[a isEqual:@1]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSOrderedSet *a = (id)[NSOrderedSet orderedSetWithObject:@1]; printf("%lld\n", (long long)[a indexOfObject:@1]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSOrderedSet *a = (id)[NSOrderedSet alloc]; id r = [a initWithArray:@1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSOrderedSet *a = (id)[NSOrderedSet orderedSetWithObject:@1]; id r = [a objectsAtIndexes:@1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSOrderedSet *a = (id)[NSOrderedSet orderedSetWithObject:@1]; id r = [a valueForKey:@1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSOrderedSet *a = (id)[NSOrderedSet orderedSetWithObject:@1]; printf("%lld\n", (long long)[a isSubsetOfOrderedSet:@1]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSOrderedSet *a = (id)[NSOrderedSet orderedSetWithObject:@1]; printf("%lld\n", (long long)[a intersectsOrderedSet:@1]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSOrderedSet *a = (id)[NSOrderedSet alloc]; id r = [a initWithSet:@1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSOrderedSet *a = (id)[NSOrderedSet alloc]; id r = [a initWithArray:@1 range:NSMakeRange(0, 1) copyItems:1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSOrderedSet *a = (id)[NSOrderedSet alloc]; id r = [a initWithOrderedSet:@1 copyItems:1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSOrderedSet orderedSetWithArray:@1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSOrderedSet orderedSetWithSet:@1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSOrderedSet orderedSetWithArray:@1 range:NSMakeRange(0, 1) copyItems:1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSMutableOrderedSet *a = (id)[NSMutableOrderedSet orderedSetWithObject:@1]; [a addObjectsFromArray:@1]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSMutableOrderedSet *a = (id)[NSMutableOrderedSet orderedSetWithObject:@1]; [a removeObjectsAtIndexes:@1]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSMutableOrderedSet *a = (id)[NSMutableOrderedSet orderedSetWithObject:@1]; [a insertObjects:@1 atIndexes:@1]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSMutableOrderedSet *a = (id)[NSMutableOrderedSet orderedSetWithObject:@1]; [a unionOrderedSet:@1]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSMutableOrderedSet *a = (id)[NSMutableOrderedSet orderedSetWithObject:@1]; [a intersectOrderedSet:@1]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSMutableOrderedSet *a = (id)[NSMutableOrderedSet orderedSetWithObject:@1]; [a minusSet:@1]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSUserDefaults *a = (id)[NSUserDefaults standardUserDefaults]; [a setObject:@1 forKey:@1]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSUserDefaults *a = (id)[NSUserDefaults standardUserDefaults]; [a setDouble:1 forKey:@1]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSUserDefaults *a = (id)[NSUserDefaults standardUserDefaults]; [a setBool:1 forKey:@1]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSUUID *a = (id)[NSUUID alloc]; id r = [a initWithUUIDString:@1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSProcessInfo *a = (id)[NSProcessInfo processInfo]; [a setProcessName:@1]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSNumberFormatter *a = (id)[[NSNumberFormatter alloc] init]; id r = [a stringFromNumber:@1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSNumberFormatter *a = (id)[[NSNumberFormatter alloc] init]; id r = [a stringForObjectValue:@1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSNumberFormatter localizedStringFromNumber:@1 numberStyle:1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSDecimalNumber *a = (id)[NSDecimalNumber alloc]; id r = [a initWithString:@1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSDecimalNumber *a = (id)[NSDecimalNumber decimalNumberWithString:@"1.5"]; id r = [a decimalNumberBySubtracting:@1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSDecimalNumber *a = (id)[NSDecimalNumber decimalNumberWithString:@"1.5"]; id r = [a decimalNumberByDividingBy:@1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSDecimalNumber *a = (id)[NSDecimalNumber decimalNumberWithString:@"1.5"]; printf("%lld\n", (long long)[a isEqual:@1]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSDecimalNumber *a = (id)[NSDecimalNumber decimalNumberWithString:@"1.5"]; id r = [a decimalNumberBySubtracting:@1 withBehavior:@1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSDecimalNumber *a = (id)[NSDecimalNumber decimalNumberWithString:@"1.5"]; id r = [a decimalNumberByDividingBy:@1 withBehavior:@1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSDecimalNumber *a = (id)[NSDecimalNumber decimalNumberWithString:@"1.5"]; id r = [a decimalNumberByRaisingToPower:1 withBehavior:@1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSDecimalNumber *a = (id)[NSDecimalNumber decimalNumberWithString:@"1.5"]; id r = [a decimalNumberByMultiplyingByPowerOf10:1 withBehavior:@1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSDecimalNumber *a = (id)[NSDecimalNumber decimalNumberWithString:@"1.5"]; id r = [a descriptionWithLocale:@1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSDecimalNumber decimalNumberWithString:@1 locale:@1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSJSONSerialization JSONObjectWithData:@1 options:1 error:NULL]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSFileHandle *a = (id)[[NSFileHandle alloc] init]; printf("%lld\n", (long long)[a writeData:@1 error:NULL]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSFileHandle fileHandleForWritingAtPath:@1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSFileHandle fileHandleForReadingFromURL:@1 error:NULL]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSFileHandle fileHandleForUpdatingURL:@1 error:NULL]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSScanner *a = (id)[NSScanner scannerWithString:@"12 ab"]; printf("%lld\n", (long long)[a scanString:@1 intoString:NULL]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSScanner *a = (id)[NSScanner scannerWithString:@"12 ab"]; printf("%lld\n", (long long)[a scanCharactersFromSet:@1 intoString:NULL]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSRegularExpression *a = (id)[NSRegularExpression regularExpressionWithPattern:@"a" options:0 error:NULL]; id r = [a matchesInString:@1 options:1 range:NSMakeRange(0, 1)]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSRegularExpression *a = (id)[NSRegularExpression regularExpressionWithPattern:@"a" options:0 error:NULL]; printf("%lld\n", (long long)[a numberOfMatchesInString:@1 options:1 range:NSMakeRange(0, 1)]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSRegularExpression *a = (id)[NSRegularExpression regularExpressionWithPattern:@"a" options:0 error:NULL]; id r = [a stringByReplacingMatchesInString:@1 options:1 range:NSMakeRange(0, 1) withTemplate:@1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSRegularExpression *a = (id)[NSRegularExpression regularExpressionWithPattern:@"a" options:0 error:NULL]; printf("%lld\n", (long long)[a replaceMatchesInString:@1 options:1 range:NSMakeRange(0, 1) withTemplate:@1]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSRegularExpression escapedPatternForString:@1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSTimeZone *a = (id)[NSTimeZone timeZoneForSecondsFromGMT:0]; id r = [a nextDaylightSavingTimeTransitionAfterDate:@1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSTimeZone *a = (id)[NSTimeZone timeZoneForSecondsFromGMT:0]; printf("%lld\n", (long long)[a isEqual:@1]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSTimeZone timeZoneWithName:@1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSLocale *a = (id)[NSLocale localeWithLocaleIdentifier:@"en_US"]; id r = [a objectForKey:@1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSLocale localeWithLocaleIdentifier:@1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSDateFormatter *a = (id)[[NSDateFormatter alloc] init]; [a setDateFormat:@1]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSDateFormatter *a = (id)[[NSDateFormatter alloc] init]; id r = [a dateFromString:@1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSDateFormatter *a = (id)[[NSDateFormatter alloc] init]; id r = [a stringForObjectValue:@1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSDateFormatter localizedStringFromDate:@1 dateStyle:1 timeStyle:1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSCalendar *a = (id)[NSCalendar calendarWithIdentifier:NSCalendarIdentifierGregorian]; id r = [a components:1 fromDate:@1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSCalendar *a = (id)[NSCalendar calendarWithIdentifier:NSCalendarIdentifierGregorian]; [a setTimeZone:@1]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSCalendar *a = (id)[NSCalendar calendarWithIdentifier:NSCalendarIdentifierGregorian]; id r = [a components:1 fromDate:@1 toDate:@1 options:1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSCalendar *a = (id)[NSCalendar calendarWithIdentifier:NSCalendarIdentifierGregorian]; printf("%lld\n", (long long)[a ordinalityOfUnit:1 inUnit:1 forDate:@1]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
} return 0; }
