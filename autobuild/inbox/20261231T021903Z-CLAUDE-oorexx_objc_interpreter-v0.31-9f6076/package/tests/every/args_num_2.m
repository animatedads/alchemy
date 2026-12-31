#import <Foundation/Foundation.h>
#include <objc/runtime.h>
/* calls with arguments of the wrong kind, or none: what a program compiled with clang and gnustep-base prints */
static void P(id r) { printf("%s\n", r ? [[r description] UTF8String] : "nil"); }
int main(void) { @autoreleasepool {
  @try { id r = [NSDictionary dictionaryWithContentsOfFile:@1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSDictionary dictionaryWithContentsOfURL:@1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSMutableDictionary *a = (id)[NSMutableDictionary dictionaryWithObject:@1 forKey:@"a"]; [a setDictionary:@1]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSSet *a = (id)[NSSet setWithObject:@1]; id r = [a valueForKey:@1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSSet *a = (id)[NSSet setWithObject:@1]; printf("%lld\n", (long long)[a intersectsSet:@1]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSSet *a = (id)[NSSet setWithObject:@1]; printf("%lld\n", (long long)[a containsObject:@1]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSSet *a = (id)[NSSet alloc]; id r = [a initWithSet:@1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSSet *a = (id)[NSSet setWithObject:@1]; id r = [a setByAddingObjectsFromSet:@1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSSet *a = (id)[NSSet setWithObject:@1]; id r = [a valueForKeyPath:@1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSSet setWithSet:@1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSMutableSet *a = (id)[NSMutableSet setWithObject:@1]; [a minusSet:@1]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSMutableSet *a = (id)[NSMutableSet setWithObject:@1]; [a addObjectsFromArray:@1]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSMutableSet *a = (id)[NSMutableSet setWithObject:@1]; [a filterUsingPredicate:@1]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSError *a = (id)[NSError alloc]; id r = [a initWithDomain:@1 code:1 userInfo:@1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSError errorWithDomain:@1 code:1 userInfo:@1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSNull *a = (id)[NSNull null]; id r = [a valueForKey:@1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { printf("%lld\n", (long long)[NSProxy isEqual:@1]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSValue *a = (id)[NSValue valueWithRange:NSMakeRange(1,2)]; printf("%lld\n", (long long)[a isEqual:@1]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSData *a = (id)[@"abc" dataUsingEncoding:4]; printf("%lld\n", (long long)[a isEqual:@1]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSData *a = (id)[NSData alloc]; id r = [a initWithBase64EncodedData:@1 options:1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSData *a = (id)[NSData alloc]; id r = [a initWithContentsOfFile:@1 options:1 error:NULL]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSData dataWithContentsOfFile:@1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSData dataWithContentsOfURL:@1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSMutableData *a = (id)[NSMutableData dataWithLength:3]; [a appendData:@1]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSDate *a = (id)[NSDate dateWithTimeIntervalSince1970:0]; printf("%.6g\n", (double)[a timeIntervalSinceDate:@1]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSDate *a = (id)[NSDate dateWithTimeIntervalSince1970:0]; printf("%lld\n", (long long)[a isEqual:@1]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSDate *a = (id)[NSDate dateWithTimeIntervalSince1970:0]; id r = [a earlierDate:@1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSPredicate *a = (id)[NSPredicate predicateWithFormat:@"self = 1"]; printf("%lld\n", (long long)[a isEqual:@1]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { [NSThread detachNewThreadSelector:NULL toTarget:@1 withObject:@1]; puts("void"); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSIndexSet *a = (id)[NSIndexSet indexSetWithIndex:3]; printf("%lld\n", (long long)[a isEqual:@1]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSCountedSet *a = (id)[NSCountedSet setWithObject:@1]; printf("%lld\n", (long long)[a countForObject:@1]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSCountedSet *a = (id)[NSCountedSet alloc]; id r = [a initWithSet:@1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSOrderedSet *a = (id)[NSOrderedSet orderedSetWithObject:@1]; printf("%lld\n", (long long)[a containsObject:@1]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSOrderedSet *a = (id)[NSOrderedSet orderedSetWithObject:@1]; id r = [a sortedArrayUsingDescriptors:@1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSOrderedSet *a = (id)[NSOrderedSet orderedSetWithObject:@1]; [a setValue:@1 forKey:@1]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSOrderedSet *a = (id)[NSOrderedSet orderedSetWithObject:@1]; printf("%lld\n", (long long)[a isSubsetOfSet:@1]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSOrderedSet *a = (id)[NSOrderedSet orderedSetWithObject:@1]; printf("%lld\n", (long long)[a intersectsSet:@1]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSOrderedSet *a = (id)[NSOrderedSet alloc]; id r = [a initWithOrderedSet:@1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSOrderedSet *a = (id)[NSOrderedSet orderedSetWithObject:@1]; id r = [a filteredOrderedSetUsingPredicate:@1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSOrderedSet *a = (id)[NSOrderedSet alloc]; id r = [a initWithArray:@1 copyItems:1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSOrderedSet *a = (id)[NSOrderedSet alloc]; id r = [a initWithSet:@1 copyItems:1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSOrderedSet orderedSetWithOrderedSet:@1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSOrderedSet orderedSetWithSet:@1 copyItems:1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSMutableOrderedSet *a = (id)[NSMutableOrderedSet orderedSetWithObject:@1]; [a sortUsingDescriptors:@1]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSMutableOrderedSet *a = (id)[NSMutableOrderedSet orderedSetWithObject:@1]; [a replaceObjectAtIndex:1 withObject:@1]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSMutableOrderedSet *a = (id)[NSMutableOrderedSet orderedSetWithObject:@1]; [a removeObjectsInArray:@1]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSMutableOrderedSet *a = (id)[NSMutableOrderedSet orderedSetWithObject:@1]; [a filterUsingPredicate:@1]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSMutableOrderedSet *a = (id)[NSMutableOrderedSet orderedSetWithObject:@1]; [a moveObjectsAtIndexes:@1 toIndex:1]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSMutableOrderedSet *a = (id)[NSMutableOrderedSet orderedSetWithObject:@1]; [a minusOrderedSet:@1]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSMutableOrderedSet *a = (id)[NSMutableOrderedSet orderedSetWithObject:@1]; [a unionSet:@1]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSMutableOrderedSet *a = (id)[NSMutableOrderedSet orderedSetWithObject:@1]; [a intersectSet:@1]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSMutableOrderedSet *a = (id)[NSMutableOrderedSet orderedSetWithObject:@1]; [a replaceObjectsAtIndexes:@1 withObjects:@1]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSUserDefaults *a = (id)[NSUserDefaults standardUserDefaults]; [a setInteger:1 forKey:@1]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSUserDefaults *a = (id)[NSUserDefaults standardUserDefaults]; [a setFloat:1 forKey:@1]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSUserDefaults *a = (id)[NSUserDefaults standardUserDefaults]; [a registerDefaults:@1]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSUserDefaults *a = (id)[NSUserDefaults standardUserDefaults]; [a setValue:@1 forKey:@1]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSUUID *a = (id)[NSUUID UUID]; printf("%lld\n", (long long)[a isEqual:@1]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSNumberFormatter *a = (id)[[NSNumberFormatter alloc] init]; id r = [a numberFromString:@1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSNumberFormatter *a = (id)[[NSNumberFormatter alloc] init]; [a setFormat:@1]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSNumberFormatter *a = (id)[[NSNumberFormatter alloc] init]; printf("%lld\n", (long long)[a getObjectValue:NULL forString:@1 errorDescription:NULL]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSDecimalNumber *a = (id)[NSDecimalNumber decimalNumberWithString:@"1.5"]; id r = [a decimalNumberByAdding:@1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSDecimalNumber *a = (id)[NSDecimalNumber decimalNumberWithString:@"1.5"]; id r = [a decimalNumberByMultiplyingBy:@1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSDecimalNumber *a = (id)[NSDecimalNumber decimalNumberWithString:@"1.5"]; printf("%lld\n", (long long)[a compare:@1]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSDecimalNumber *a = (id)[NSDecimalNumber decimalNumberWithString:@"1.5"]; printf("%lld\n", (long long)[a isEqualToNumber:@1]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSDecimalNumber *a = (id)[NSDecimalNumber alloc]; id r = [a initWithString:@1 locale:@1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSDecimalNumber *a = (id)[NSDecimalNumber decimalNumberWithString:@"1.5"]; id r = [a decimalNumberByAdding:@1 withBehavior:@1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSDecimalNumber *a = (id)[NSDecimalNumber decimalNumberWithString:@"1.5"]; id r = [a decimalNumberByMultiplyingBy:@1 withBehavior:@1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSDecimalNumber *a = (id)[NSDecimalNumber decimalNumberWithString:@"1.5"]; id r = [a decimalNumberByRoundingAccordingToBehavior:@1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSDecimalNumber decimalNumberWithString:@1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { [NSDecimalNumber setDefaultBehavior:@1]; puts("void"); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSFileHandle *a = (id)[[NSFileHandle alloc] init]; [a writeData:@1]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSFileHandle fileHandleForReadingAtPath:@1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSFileHandle fileHandleForUpdatingAtPath:@1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSFileHandle fileHandleForWritingToURL:@1 error:NULL]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSScanner *a = (id)[NSScanner scannerWithString:@"12 ab"]; printf("%lld\n", (long long)[a scanUpToString:@1 intoString:NULL]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSScanner *a = (id)[NSScanner scannerWithString:@"12 ab"]; printf("%lld\n", (long long)[a scanUpToCharactersFromSet:@1 intoString:NULL]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSRegularExpression *a = (id)[NSRegularExpression alloc]; id r = [a initWithPattern:@1 options:1 error:NULL]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSRegularExpression *a = (id)[NSRegularExpression regularExpressionWithPattern:@"a" options:0 error:NULL]; id r = [a firstMatchInString:@1 options:1 range:NSMakeRange(0, 1)]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSRegularExpression *a = (id)[NSRegularExpression regularExpressionWithPattern:@"a" options:0 error:NULL]; P(NSStringFromRange([a rangeOfFirstMatchInString:@1 options:1 range:NSMakeRange(0, 1)])); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSRegularExpression *a = (id)[NSRegularExpression regularExpressionWithPattern:@"a" options:0 error:NULL]; id r = [a replacementStringForResult:@1 inString:@1 offset:1 template:@1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
} return 0; }
