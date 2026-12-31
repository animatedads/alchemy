#import <Foundation/Foundation.h>
#include <objc/runtime.h>
/* calls with arguments of the wrong kind, or none: what a program compiled with clang and gnustep-base prints */
static void P(id r) { printf("%s\n", r ? [[r description] UTF8String] : "nil"); }
int main(void) { @autoreleasepool {
  @try { NSArray *a = (id)@[@1,@2]; printf("%lld\n", (long long)[a indexOfObjectIdenticalTo:nil inRange:NSMakeRange(0, 0)]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSMutableArray *a = (id)[NSMutableArray arrayWithObjects:@1,@2,nil]; [a insertObject:nil atIndex:0]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSMutableArray *a = (id)[NSMutableArray arrayWithObjects:@1,@2,nil]; [a setObject:nil atIndexedSubscript:0]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSDictionary *a = (id)@{@"a":@1}; id r = [a objectForKeyedSubscript:nil]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSDictionary *a = (id)@{@"a":@1}; printf("%lld\n", (long long)[a isEqual:nil]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSDictionary dictionaryWithContentsOfFile:nil]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSDictionary dictionaryWithContentsOfURL:nil]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSSet *a = (id)[NSSet setWithObject:@1]; printf("%lld\n", (long long)[a intersectsSet:nil]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSSet *a = (id)[NSSet setWithObject:@1]; printf("%lld\n", (long long)[a containsObject:nil]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSSet *a = (id)[NSSet setWithObject:@1]; printf("%lld\n", (long long)[a isEqualToSet:nil]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSSet setWithObject:nil]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSMutableSet *a = (id)[NSMutableSet setWithObject:@1]; [a addObject:nil]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSCharacterSet *a = (id)[NSCharacterSet decimalDigitCharacterSet]; printf("%lld\n", (long long)[a characterIsMember:0]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSCharacterSet *a = (id)[NSCharacterSet decimalDigitCharacterSet]; printf("%lld\n", (long long)[a longCharacterIsMember:0]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { printf("%lld\n", (long long)[NSProxy isEqual:nil]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSValue *a = (id)[NSValue valueWithRange:NSMakeRange(1,2)]; printf("%lld\n", (long long)[a isEqual:nil]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSData *a = (id)[@"abc" dataUsingEncoding:4]; printf("%lld\n", (long long)[a isEqual:nil]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSData *a = (id)[NSData alloc]; id r = [a initWithBase64EncodedData:nil options:0]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSData *a = (id)[NSData alloc]; id r = [a initWithContentsOfFile:nil options:0 error:NULL]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSData dataWithContentsOfFile:nil]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSData dataWithContentsOfURL:nil]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSDate *a = (id)[NSDate dateWithTimeIntervalSince1970:0]; printf("%lld\n", (long long)[a isEqual:nil]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSDate *a = (id)[NSDate alloc]; id r = [a initWithTimeIntervalSinceReferenceDate:0]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSDate dateWithTimeIntervalSinceReferenceDate:0]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSPredicate *a = (id)[NSPredicate predicateWithFormat:@"self = 1"]; printf("%lld\n", (long long)[a isEqual:nil]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSPredicate predicateWithValue:0]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { [NSThread detachNewThreadSelector:NULL toTarget:nil withObject:nil]; puts("void"); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSIndexSet *a = (id)[NSIndexSet indexSetWithIndex:3]; printf("%lld\n", (long long)[a isEqual:nil]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSIndexSet *a = (id)[NSIndexSet indexSetWithIndex:3]; printf("%lld\n", (long long)[a indexLessThanIndex:0]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSIndexSet *a = (id)[NSIndexSet indexSetWithIndex:3]; printf("%lld\n", (long long)[a countOfIndexesInRange:NSMakeRange(0, 0)]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSIndexSet *a = (id)[NSIndexSet indexSetWithIndex:3]; printf("%lld\n", (long long)[a indexInRange:NSMakeRange(0, 0) options:0 passingTest:nil]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSIndexSet *a = (id)[NSIndexSet indexSetWithIndex:3]; printf("%lld\n", (long long)[a indexLessThanOrEqualToIndex:0]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSCountedSet *a = (id)[NSCountedSet setWithObject:@1]; printf("%lld\n", (long long)[a countForObject:nil]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSOrderedSet *a = (id)[NSOrderedSet orderedSetWithObject:@1]; printf("%lld\n", (long long)[a isEqualToOrderedSet:nil]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSOrderedSet *a = (id)[NSOrderedSet orderedSetWithObject:@1]; id r = [a objectAtIndexedSubscript:0]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSOrderedSet *a = (id)[NSOrderedSet orderedSetWithObject:@1]; printf("%lld\n", (long long)[a containsObject:nil]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSOrderedSet *a = (id)[NSOrderedSet orderedSetWithObject:@1]; printf("%lld\n", (long long)[a isSubsetOfSet:nil]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSOrderedSet *a = (id)[NSOrderedSet orderedSetWithObject:@1]; printf("%lld\n", (long long)[a intersectsSet:nil]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSOrderedSet *a = (id)[NSOrderedSet alloc]; id r = [a initWithObject:nil]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSOrderedSet *a = (id)[NSOrderedSet orderedSetWithObject:@1]; printf("%lld\n", (long long)[a indexOfObject:nil inSortedRange:NSMakeRange(0, 0) options:0 usingComparator:nil]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSMutableOrderedSet *a = (id)[NSMutableOrderedSet orderedSetWithObject:@1]; [a replaceObjectAtIndex:0 withObject:nil]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSUserDefaults *a = (id)[NSUserDefaults standardUserDefaults]; id r = [a objectForKey:nil]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSUserDefaults *a = (id)[NSUserDefaults standardUserDefaults]; id r = [a arrayForKey:nil]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSUserDefaults *a = (id)[NSUserDefaults standardUserDefaults]; printf("%lld\n", (long long)[a integerForKey:nil]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSUserDefaults *a = (id)[NSUserDefaults standardUserDefaults]; printf("%.6g\n", (double)[a floatForKey:nil]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSUserDefaults *a = (id)[NSUserDefaults standardUserDefaults]; id r = [a stringArrayForKey:nil]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSUUID *a = (id)[NSUUID UUID]; printf("%lld\n", (long long)[a isEqual:nil]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSNumberFormatter *a = (id)[[NSNumberFormatter alloc] init]; id r = [a numberFromString:nil]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { [NSNumberFormatter setDefaultFormatterBehavior:0]; puts("void"); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSDecimalNumber *a = (id)[NSDecimalNumber decimalNumberWithString:@"1.5"]; printf("%lld\n", (long long)[a compare:nil]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSDecimalNumber *a = (id)[NSDecimalNumber decimalNumberWithString:@"1.5"]; printf("%lld\n", (long long)[a isEqualToNumber:nil]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSDecimalNumber *a = (id)[NSDecimalNumber alloc]; id r = [a initWithFloat:0]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSDecimalNumber *a = (id)[NSDecimalNumber alloc]; id r = [a initWithInteger:0]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSDecimalNumber *a = (id)[NSDecimalNumber alloc]; id r = [a initWithLongLong:0]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSDecimalNumber *a = (id)[NSDecimalNumber alloc]; id r = [a initWithUnsignedInt:0]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSDecimalNumber *a = (id)[NSDecimalNumber decimalNumberWithString:@"1.5"]; id r = [a decimalNumberByRaisingToPower:0]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSDecimalNumber *a = (id)[NSDecimalNumber decimalNumberWithString:@"1.5"]; id r = [a decimalNumberByMultiplyingByPowerOf10:0]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSDecimalNumber *a = (id)[NSDecimalNumber decimalNumberWithString:@"1.5"]; id r = [a copyWithZone:NULL]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSDecimalNumber numberWithFloat:0]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSDecimalNumber numberWithInteger:0]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSDecimalNumber numberWithLongLong:0]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSDecimalNumber numberWithUnsignedInt:0]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSDecimalNumber decimalNumberWithMantissa:0 exponent:0 isNegative:0]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { [NSDecimalNumber setDefaultBehavior:nil]; puts("void"); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { printf("%lld\n", (long long)[NSJSONSerialization isValidJSONObject:nil]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSFileHandle fileHandleForReadingAtPath:nil]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSFileHandle fileHandleForUpdatingAtPath:nil]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSFileHandle fileHandleForWritingToURL:nil error:NULL]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSScanner *a = (id)[NSScanner scannerWithString:@"12 ab"]; printf("%lld\n", (long long)[a scanInt:NULL]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSScanner *a = (id)[NSScanner scannerWithString:@"12 ab"]; printf("%lld\n", (long long)[a scanLongLong:NULL]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSScanner *a = (id)[NSScanner scannerWithString:@"12 ab"]; printf("%lld\n", (long long)[a scanFloat:NULL]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSScanner *a = (id)[NSScanner scannerWithString:@"12 ab"]; printf("%lld\n", (long long)[a scanUpToString:nil intoString:NULL]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSScanner *a = (id)[NSScanner scannerWithString:@"12 ab"]; printf("%lld\n", (long long)[a scanHexLongLong:NULL]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSRegularExpression *a = (id)[NSRegularExpression alloc]; id r = [a initWithPattern:nil options:0 error:NULL]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSRegularExpression regularExpressionWithPattern:nil options:0 error:NULL]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSTimeZone *a = (id)[NSTimeZone timeZoneForSecondsFromGMT:0]; printf("%lld\n", (long long)[a isEqualToTimeZone:nil]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSDateFormatter *a = (id)[[NSDateFormatter alloc] init]; printf("%lld\n", (long long)[a getObjectValue:NULL forString:nil errorDescription:NULL]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSCalendar *a = (id)[NSCalendar calendarWithIdentifier:NSCalendarIdentifierGregorian]; printf("%lld\n", (long long)[a isEqual:nil]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSKeyedArchiver classNameForClass:Nil]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSKeyedUnarchiver unarchiveObjectWithFile:nil]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
} return 0; }
