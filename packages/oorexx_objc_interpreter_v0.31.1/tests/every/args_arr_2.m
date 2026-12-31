#import <Foundation/Foundation.h>
#include <objc/runtime.h>
/* calls with arguments of the wrong kind, or none: what a program compiled with clang and gnustep-base prints */
static void P(id r) { printf("%s\n", r ? [[r description] UTF8String] : "nil"); }
int main(void) { @autoreleasepool {
  @try { NSNull *a = (id)[NSNull null]; id r = [a valueForKey:@[@"a", @1]]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { printf("%lld\n", (long long)[NSProxy isEqual:@[@"a", @1]]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSValue *a = (id)[NSValue valueWithRange:NSMakeRange(1,2)]; printf("%lld\n", (long long)[a isEqual:@[@"a", @1]]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSData *a = (id)[@"abc" dataUsingEncoding:4]; printf("%lld\n", (long long)[a isEqual:@[@"a", @1]]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSData *a = (id)[NSData alloc]; id r = [a initWithBase64EncodedData:@[@"a", @1] options:2]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSData *a = (id)[NSData alloc]; id r = [a initWithContentsOfFile:@[@"a", @1] options:2 error:NULL]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSData dataWithContentsOfFile:@[@"a", @1]]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSData dataWithContentsOfURL:@[@"a", @1]]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSMutableData *a = (id)[NSMutableData dataWithLength:3]; [a appendData:@[@"a", @1]]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSDate *a = (id)[NSDate dateWithTimeIntervalSince1970:0]; printf("%.6g\n", (double)[a timeIntervalSinceDate:@[@"a", @1]]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSDate *a = (id)[NSDate dateWithTimeIntervalSince1970:0]; printf("%lld\n", (long long)[a isEqual:@[@"a", @1]]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSDate *a = (id)[NSDate dateWithTimeIntervalSince1970:0]; id r = [a earlierDate:@[@"a", @1]]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSPredicate *a = (id)[NSPredicate predicateWithFormat:@"self = 1"]; printf("%lld\n", (long long)[a isEqual:@[@"a", @1]]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { [NSThread detachNewThreadSelector:NULL toTarget:@[@"a", @1] withObject:@[@"a", @1]]; puts("void"); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSIndexSet *a = (id)[NSIndexSet indexSetWithIndex:3]; printf("%lld\n", (long long)[a isEqual:@[@"a", @1]]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSCountedSet *a = (id)[NSCountedSet setWithObject:@1]; printf("%lld\n", (long long)[a countForObject:@[@"a", @1]]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSOrderedSet *a = (id)[NSOrderedSet orderedSetWithObject:@1]; printf("%lld\n", (long long)[a isEqualToOrderedSet:@[@"a", @1]]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSOrderedSet *a = (id)[NSOrderedSet orderedSetWithObject:@1]; printf("%lld\n", (long long)[a containsObject:@[@"a", @1]]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSOrderedSet *a = (id)[NSOrderedSet orderedSetWithObject:@1]; [a setValue:@[@"a", @1] forKey:@[@"a", @1]]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSOrderedSet *a = (id)[NSOrderedSet orderedSetWithObject:@1]; id r = [a filteredOrderedSetUsingPredicate:@[@"a", @1]]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSMutableOrderedSet *a = (id)[NSMutableOrderedSet orderedSetWithObject:@1]; [a replaceObjectAtIndex:2 withObject:@[@"a", @1]]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSMutableOrderedSet *a = (id)[NSMutableOrderedSet orderedSetWithObject:@1]; [a filterUsingPredicate:@[@"a", @1]]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSMutableOrderedSet *a = (id)[NSMutableOrderedSet orderedSetWithObject:@1]; [a moveObjectsAtIndexes:@[@"a", @1] toIndex:2]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSMutableOrderedSet *a = (id)[NSMutableOrderedSet orderedSetWithObject:@1]; [a replaceObjectsAtIndexes:@[@"a", @1] withObjects:@[@"a", @1]]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSUserDefaults *a = (id)[NSUserDefaults standardUserDefaults]; [a setInteger:2 forKey:@[@"a", @1]]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSUserDefaults *a = (id)[NSUserDefaults standardUserDefaults]; [a setFloat:2 forKey:@[@"a", @1]]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSUserDefaults *a = (id)[NSUserDefaults standardUserDefaults]; [a registerDefaults:@[@"a", @1]]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSUserDefaults *a = (id)[NSUserDefaults standardUserDefaults]; [a setValue:@[@"a", @1] forKey:@[@"a", @1]]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSUUID *a = (id)[NSUUID UUID]; printf("%lld\n", (long long)[a isEqual:@[@"a", @1]]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSNumberFormatter *a = (id)[[NSNumberFormatter alloc] init]; id r = [a numberFromString:@[@"a", @1]]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSNumberFormatter *a = (id)[[NSNumberFormatter alloc] init]; [a setFormat:@[@"a", @1]]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSNumberFormatter *a = (id)[[NSNumberFormatter alloc] init]; printf("%lld\n", (long long)[a getObjectValue:NULL forString:@[@"a", @1] errorDescription:NULL]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSDecimalNumber *a = (id)[NSDecimalNumber alloc]; id r = [a initWithString:@[@"a", @1] locale:@[@"a", @1]]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSDecimalNumber *a = (id)[NSDecimalNumber decimalNumberWithString:@"1.5"]; id r = [a decimalNumberByRoundingAccordingToBehavior:@[@"a", @1]]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSDecimalNumber decimalNumberWithString:@[@"a", @1]]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { [NSDecimalNumber setDefaultBehavior:@[@"a", @1]]; puts("void"); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { printf("%lld\n", (long long)[NSJSONSerialization isValidJSONObject:@[@"a", @1]]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSFileHandle *a = (id)[[NSFileHandle alloc] init]; [a writeData:@[@"a", @1]]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSFileHandle fileHandleForReadingAtPath:@[@"a", @1]]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSFileHandle fileHandleForUpdatingAtPath:@[@"a", @1]]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSFileHandle fileHandleForWritingToURL:@[@"a", @1] error:NULL]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSScanner *a = (id)[NSScanner scannerWithString:@"12 ab"]; printf("%lld\n", (long long)[a scanUpToString:@[@"a", @1] intoString:NULL]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSScanner *a = (id)[NSScanner scannerWithString:@"12 ab"]; printf("%lld\n", (long long)[a scanUpToCharactersFromSet:@[@"a", @1] intoString:NULL]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSRegularExpression *a = (id)[NSRegularExpression alloc]; id r = [a initWithPattern:@[@"a", @1] options:2 error:NULL]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSRegularExpression *a = (id)[NSRegularExpression regularExpressionWithPattern:@"a" options:0 error:NULL]; id r = [a firstMatchInString:@[@"a", @1] options:2 range:NSMakeRange(0, 2)]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSRegularExpression *a = (id)[NSRegularExpression regularExpressionWithPattern:@"a" options:0 error:NULL]; P(NSStringFromRange([a rangeOfFirstMatchInString:@[@"a", @1] options:2 range:NSMakeRange(0, 2)])); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSRegularExpression *a = (id)[NSRegularExpression regularExpressionWithPattern:@"a" options:0 error:NULL]; id r = [a replacementStringForResult:@[@"a", @1] inString:@[@"a", @1] offset:2 template:@[@"a", @1]]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSRegularExpression regularExpressionWithPattern:@[@"a", @1] options:2 error:NULL]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSTimeZone *a = (id)[NSTimeZone alloc]; id r = [a initWithName:@[@"a", @1]]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSTimeZone *a = (id)[NSTimeZone timeZoneForSecondsFromGMT:0]; printf("%.6g\n", (double)[a daylightSavingTimeOffsetForDate:@[@"a", @1]]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSLocale *a = (id)[NSLocale alloc]; id r = [a initWithLocaleIdentifier:@[@"a", @1]]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSLocale canonicalLocaleIdentifierFromString:@[@"a", @1]]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSDateFormatter *a = (id)[[NSDateFormatter alloc] init]; [a setTimeZone:@[@"a", @1]]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSDateFormatter *a = (id)[[NSDateFormatter alloc] init]; id r = [a stringFromDate:@[@"a", @1]]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSDateFormatter *a = (id)[[NSDateFormatter alloc] init]; printf("%lld\n", (long long)[a getObjectValue:NULL forString:@[@"a", @1] errorDescription:NULL]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSDateFormatter dateFormatFromTemplate:@[@"a", @1] options:2 locale:@[@"a", @1]]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSCalendar *a = (id)[NSCalendar calendarWithIdentifier:NSCalendarIdentifierGregorian]; id r = [a dateFromComponents:@[@"a", @1]]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSCalendar *a = (id)[NSCalendar calendarWithIdentifier:NSCalendarIdentifierGregorian]; printf("%lld\n", (long long)[a component:2 fromDate:@[@"a", @1]]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSCalendar *a = (id)[NSCalendar calendarWithIdentifier:NSCalendarIdentifierGregorian]; id r = [a dateByAddingComponents:@[@"a", @1] toDate:@[@"a", @1] options:2]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSCalendar *a = (id)[NSCalendar calendarWithIdentifier:NSCalendarIdentifierGregorian]; [a getHour:NULL minute:NULL second:NULL nanosecond:NULL fromDate:@[@"a", @1]]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSCalendar *a = (id)[NSCalendar calendarWithIdentifier:NSCalendarIdentifierGregorian]; printf("%lld\n", (long long)[a isEqual:@[@"a", @1]]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSKeyedArchiver *a = (id)[[NSKeyedArchiver alloc] init]; [a setClassName:@[@"a", @1] forClass:Nil]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSKeyedUnarchiver *a = (id)[[NSKeyedUnarchiver alloc] init]; printf("%lld\n", (long long)[a decodeIntForKey:@[@"a", @1]]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSKeyedUnarchiver *a = (id)[[NSKeyedUnarchiver alloc] init]; printf("%lld\n", (long long)[a decodeInt32ForKey:@[@"a", @1]]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSKeyedUnarchiver *a = (id)[[NSKeyedUnarchiver alloc] init]; printf("%.6g\n", (double)[a decodeDoubleForKey:@[@"a", @1]]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSKeyedUnarchiver *a = (id)[[NSKeyedUnarchiver alloc] init]; printf("%lld\n", (long long)[a decodeBoolForKey:@[@"a", @1]]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSKeyedUnarchiver *a = (id)[[NSKeyedUnarchiver alloc] init]; Class r = [a classForClassName:@[@"a", @1]]; printf("%s\n", r ? class_getName(r) : "Nil"); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSKeyedUnarchiver unarchivedObjectOfClass:Nil fromData:@[@"a", @1] error:NULL]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSKeyedUnarchiver unarchiveObjectWithFile:@[@"a", @1]]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSCache *a = (id)[[NSCache alloc] init]; id r = [a objectForKey:@[@"a", @1]]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSHashTable *a = (id)[NSHashTable weakObjectsHashTable]; printf("%lld\n", (long long)[a containsObject:@[@"a", @1]]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSHashTable *a = (id)[NSHashTable weakObjectsHashTable]; printf("%lld\n", (long long)[a intersectsHashTable:@[@"a", @1]]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSHashTable *a = (id)[NSHashTable weakObjectsHashTable]; printf("%lld\n", (long long)[a isEqualToHashTable:@[@"a", @1]]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSHashTable *a = (id)[NSHashTable weakObjectsHashTable]; printf("%lld\n", (long long)[a isEqual:@[@"a", @1]]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSURL *a = (id)[NSURL alloc]; id r = [a initWithString:@[@"a", @1]]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSURL *a = (id)[NSURL URLWithString:@"http://a.b/c"]; id r = [a URLByAppendingPathComponent:@[@"a", @1]]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSURL *a = (id)[NSURL URLWithString:@"http://a.b/c"]; id r = [a URLByAppendingPathExtension:@[@"a", @1]]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSURL *a = (id)[NSURL alloc]; id r = [a initWithString:@[@"a", @1] relativeToURL:@[@"a", @1]]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSURL *a = (id)[NSURL URLWithString:@"http://a.b/c"]; printf("%lld\n", (long long)[a checkResourceIsReachableAndReturnError:NULL]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSURL URLWithString:@[@"a", @1]]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
} return 0; }
