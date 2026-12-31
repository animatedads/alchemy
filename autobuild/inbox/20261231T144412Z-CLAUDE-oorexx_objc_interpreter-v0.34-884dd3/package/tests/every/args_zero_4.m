#import <Foundation/Foundation.h>
#include <objc/runtime.h>
/* calls with arguments of the wrong kind, or none: what a program compiled with clang and gnustep-base prints */
static void P(id r) { printf("%s\n", r ? [[r description] UTF8String] : "nil"); }
int main(void) { @autoreleasepool {
  @try { NSNumber *a = (id)[NSNumber alloc]; id r = [a initWithShort:0]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSNumber *a = (id)[NSNumber alloc]; id r = [a initWithUnsignedInt:0]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSNumber *a = (id)[NSNumber alloc]; id r = [a initWithUnsignedLong:0]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSNumber *a = (id)[NSNumber alloc]; id r = [a initWithUnsignedLongLong:0]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSNumber *a = (id)@5; id r = [a copyWithZone:NULL]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSNumber numberWithInt:0]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSNumber numberWithLong:0]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSNumber numberWithUnsignedInt:0]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSNumber numberWithFloat:0]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSNumber numberWithChar:0]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSNumber numberWithUnsignedLong:0]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSNumber numberWithShort:0]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSNumber numberWithUnsignedShort:0]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSArray *a = (id)@[@1,@2]; id r = [a objectAtIndexedSubscript:0]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSArray *a = (id)@[@1,@2]; printf("%lld\n", (long long)[a indexOfObject:nil]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSArray *a = (id)@[@1,@2]; printf("%lld\n", (long long)[a isEqual:nil]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSArray *a = (id)@[@1,@2]; printf("%lld\n", (long long)[a indexOfObjectIdenticalTo:nil]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSArray *a = (id)@[@1,@2]; id r = [a firstObjectCommonWithArray:nil]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSArray *a = (id)@[@1,@2]; printf("%lld\n", (long long)[a indexOfObject:nil inSortedRange:NSMakeRange(0, 0) options:0 usingComparator:nil]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSArray arrayWithObject:nil]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSArray arrayWithContentsOfFile:nil]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSArray arrayWithContentsOfURL:nil]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSMutableArray *a = (id)[NSMutableArray arrayWithObjects:@1,@2,nil]; [a addObject:nil]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSMutableArray *a = (id)[NSMutableArray arrayWithObjects:@1,@2,nil]; [a replaceObjectAtIndex:0 withObject:nil]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSDictionary *a = (id)@{@"a":@1}; id r = [a objectForKey:nil]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSDictionary *a = (id)@{@"a":@1}; id r = [a valueForKey:nil]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSDictionary *a = (id)@{@"a":@1}; printf("%lld\n", (long long)[a isEqualToDictionary:nil]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSDictionary *a = (id)[NSDictionary alloc]; id r = [a initWithContentsOfFile:nil]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSDictionary *a = (id)[NSDictionary alloc]; id r = [a initWithContentsOfURL:nil]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSDictionary dictionaryWithObject:nil forKey:nil]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSMutableDictionary *a = (id)[NSMutableDictionary dictionaryWithObject:@1 forKey:@"a"]; [a setObject:nil forKey:nil]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSSet *a = (id)[NSSet setWithObject:@1]; printf("%lld\n", (long long)[a isSubsetOfSet:nil]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSSet *a = (id)[NSSet setWithObject:@1]; id r = [a setByAddingObject:nil]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSSet *a = (id)[NSSet setWithObject:@1]; id r = [a member:nil]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSSet *a = (id)[NSSet setWithObject:@1]; printf("%lld\n", (long long)[a isEqual:nil]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSNull *a = (id)[NSNull null]; id r = [a copyWithZone:NULL]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSCharacterSet characterSetWithCharactersInString:nil]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSValue *a = (id)[NSValue valueWithRange:NSMakeRange(1,2)]; printf("%lld\n", (long long)[a isEqualToValue:nil]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSData *a = (id)[@"abc" dataUsingEncoding:4]; printf("%lld\n", (long long)[a isEqualToData:nil]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSData *a = (id)[NSData alloc]; id r = [a initWithContentsOfFile:nil]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSData *a = (id)[@"abc" dataUsingEncoding:4]; id r = [a base64EncodedStringWithOptions:0]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSData *a = (id)[NSData alloc]; id r = [a initWithBase64EncodedString:nil options:0]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSData dataWithContentsOfFile:nil options:0 error:NULL]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSData dataWithContentsOfURL:nil options:0 error:NULL]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSDate *a = (id)[NSDate dateWithTimeIntervalSince1970:0]; printf("%lld\n", (long long)[a compare:nil]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSDate *a = (id)[NSDate dateWithTimeIntervalSince1970:0]; printf("%lld\n", (long long)[a isEqualToDate:nil]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSSortDescriptor *a = (id)[NSSortDescriptor sortDescriptorWithKey:@"a" ascending:YES]; printf("%lld\n", (long long)[a compareObject:nil toObject:nil]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSSortDescriptor *a = (id)[NSSortDescriptor sortDescriptorWithKey:@"a" ascending:YES]; printf("%lld\n", (long long)[a isEqual:nil]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSPredicate *a = (id)[NSPredicate predicateWithFormat:@"self = 1"]; printf("%lld\n", (long long)[a evaluateWithObject:nil]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSPredicate *a = (id)[NSPredicate predicateWithFormat:@"self = 1"]; printf("%lld\n", (long long)[a evaluateWithObject:nil substitutionVariables:nil]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSPredicate predicateWithFormat:nil argumentArray:nil]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSOperationQueue *a = (id)[[NSOperationQueue alloc] init]; [a addOperation:nil]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSIndexSet *a = (id)[NSIndexSet indexSetWithIndex:3]; printf("%lld\n", (long long)[a containsIndex:0]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSIndexSet *a = (id)[NSIndexSet indexSetWithIndex:3]; printf("%lld\n", (long long)[a indexGreaterThanIndex:0]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSIndexSet *a = (id)[NSIndexSet indexSetWithIndex:3]; printf("%lld\n", (long long)[a intersectsIndexesInRange:NSMakeRange(0, 0)]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSIndexSet *a = (id)[NSIndexSet indexSetWithIndex:3]; printf("%lld\n", (long long)[a indexGreaterThanOrEqualToIndex:0]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSCountedSet *a = (id)[NSCountedSet setWithObject:@1]; [a addObject:nil]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSOrderedSet *a = (id)[NSOrderedSet orderedSetWithObject:@1]; printf("%lld\n", (long long)[a isEqual:nil]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSOrderedSet *a = (id)[NSOrderedSet orderedSetWithObject:@1]; id r = [a objectAtIndex:0]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSOrderedSet *a = (id)[NSOrderedSet orderedSetWithObject:@1]; printf("%lld\n", (long long)[a indexOfObject:nil]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSOrderedSet *a = (id)[NSOrderedSet orderedSetWithObject:@1]; printf("%lld\n", (long long)[a isSubsetOfOrderedSet:nil]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSOrderedSet *a = (id)[NSOrderedSet orderedSetWithObject:@1]; printf("%lld\n", (long long)[a intersectsOrderedSet:nil]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSOrderedSet orderedSetWithObject:nil]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSMutableOrderedSet *a = (id)[NSMutableOrderedSet orderedSetWithObject:@1]; [a addObject:nil]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSMutableOrderedSet *a = (id)[NSMutableOrderedSet orderedSetWithObject:@1]; [a insertObject:nil atIndex:0]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSMutableOrderedSet *a = (id)[NSMutableOrderedSet orderedSetWithObject:@1]; [a setObject:nil atIndexedSubscript:0]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSMutableOrderedSet *a = (id)[NSMutableOrderedSet orderedSetWithObject:@1]; [a setObject:nil atIndex:0]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSUserDefaults *a = (id)[NSUserDefaults standardUserDefaults]; id r = [a stringForKey:nil]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSUserDefaults *a = (id)[NSUserDefaults standardUserDefaults]; id r = [a dictionaryForKey:nil]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSUserDefaults *a = (id)[NSUserDefaults standardUserDefaults]; printf("%.6g\n", (double)[a doubleForKey:nil]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSUserDefaults *a = (id)[NSUserDefaults standardUserDefaults]; printf("%lld\n", (long long)[a boolForKey:nil]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSUserDefaults *a = (id)[NSUserDefaults standardUserDefaults]; id r = [a dataForKey:nil]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSUserDefaults *a = (id)[NSUserDefaults standardUserDefaults]; id r = [a valueForKey:nil]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSUUID *a = (id)[NSUUID alloc]; id r = [a initWithUUIDString:nil]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSDecimalNumber *a = (id)[NSDecimalNumber decimalNumberWithString:@"1.5"]; printf("%lld\n", (long long)[a isEqual:nil]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSDecimalNumber *a = (id)[NSDecimalNumber alloc]; id r = [a initWithDouble:0]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSDecimalNumber *a = (id)[NSDecimalNumber alloc]; id r = [a initWithInt:0]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSDecimalNumber *a = (id)[NSDecimalNumber alloc]; id r = [a initWithLong:0]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSDecimalNumber *a = (id)[NSDecimalNumber alloc]; id r = [a initWithUnsignedInteger:0]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSDecimalNumber *a = (id)[NSDecimalNumber alloc]; id r = [a initWithBool:0]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
} return 0; }
