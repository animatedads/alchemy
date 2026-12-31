#import <Foundation/Foundation.h>
#include <objc/runtime.h>
/* calls with arguments of the wrong kind, or none: what a program compiled with clang and gnustep-base prints */
static void P(id r) { printf("%s\n", r ? [[r description] UTF8String] : "nil"); }
int main(void) { @autoreleasepool {
  @try { NSNumber *a = (id)@5; printf("%lld\n", (long long)[a isEqual:@[@"a", @1]]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSArray *a = (id)@[@1,@2]; id r = [a filteredArrayUsingPredicate:@[@"a", @1]]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSArray *a = (id)@[@1,@2]; printf("%lld\n", (long long)[a indexOfObject:@[@"a", @1]]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSArray *a = (id)@[@1,@2]; id r = [a componentsJoinedByString:@[@"a", @1]]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSArray *a = (id)@[@1,@2]; printf("%lld\n", (long long)[a isEqual:@[@"a", @1]]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSArray *a = (id)@[@1,@2]; printf("%lld\n", (long long)[a indexOfObjectIdenticalTo:@[@"a", @1]]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSArray *a = (id)@[@1,@2]; id r = [a valueForKeyPath:@[@"a", @1]]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSArray *a = (id)@[@1,@2]; id r = [a firstObjectCommonWithArray:@[@"a", @1]]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSArray *a = (id)@[@1,@2]; id r = [a descriptionWithLocale:@[@"a", @1]]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSArray arrayWithContentsOfFile:@[@"a", @1]]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSArray arrayWithContentsOfURL:@[@"a", @1]]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSMutableArray *a = (id)[NSMutableArray arrayWithObjects:@1,@2,nil]; [a filterUsingPredicate:@[@"a", @1]]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSMutableArray *a = (id)[NSMutableArray arrayWithObjects:@1,@2,nil]; [a replaceObjectAtIndex:2 withObject:@[@"a", @1]]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSDictionary *a = (id)@{@"a":@1}; id r = [a objectForKey:@[@"a", @1]]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSDictionary *a = (id)@{@"a":@1}; printf("%lld\n", (long long)[a isEqualToDictionary:@[@"a", @1]]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSDictionary *a = (id)[NSDictionary alloc]; id r = [a initWithContentsOfFile:@[@"a", @1]]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSDictionary *a = (id)[NSDictionary alloc]; id r = [a initWithContentsOfURL:@[@"a", @1]]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSDictionary *a = (id)@{@"a":@1}; id r = [a descriptionWithLocale:@[@"a", @1]]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSMutableDictionary *a = (id)[NSMutableDictionary dictionaryWithObject:@1 forKey:@"a"]; [a addEntriesFromDictionary:@[@"a", @1]]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSSet *a = (id)[NSSet setWithObject:@1]; printf("%lld\n", (long long)[a isSubsetOfSet:@[@"a", @1]]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSSet *a = (id)[NSSet setWithObject:@1]; id r = [a member:@[@"a", @1]]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSSet *a = (id)[NSSet setWithObject:@1]; printf("%lld\n", (long long)[a isEqual:@[@"a", @1]]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSSet *a = (id)[NSSet setWithObject:@1]; id r = [a filteredSetUsingPredicate:@[@"a", @1]]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSMutableSet *a = (id)[NSMutableSet setWithObject:@1]; [a intersectSet:@[@"a", @1]]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSCharacterSet *a = (id)[NSCharacterSet decimalDigitCharacterSet]; printf("%lld\n", (long long)[a isSupersetOfSet:@[@"a", @1]]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSCharacterSet characterSetWithCharactersInString:@[@"a", @1]]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSValue *a = (id)[NSValue valueWithRange:NSMakeRange(1,2)]; printf("%lld\n", (long long)[a isEqualToValue:@[@"a", @1]]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSData *a = (id)[NSData alloc]; id r = [a initWithContentsOfFile:@[@"a", @1]]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSData *a = (id)[NSData alloc]; id r = [a initWithBase64EncodedString:@[@"a", @1] options:2]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSData *a = (id)[@"abc" dataUsingEncoding:4]; P(NSStringFromRange([a rangeOfData:@[@"a", @1] options:2 range:NSMakeRange(0, 2)])); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSData *a = (id)[NSData alloc]; id r = [a initWithContentsOfURL:@[@"a", @1]]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSData *a = (id)[NSData alloc]; id r = [a initWithContentsOfURL:@[@"a", @1] options:2 error:NULL]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSData dataWithData:@[@"a", @1]]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSData dataWithContentsOfFile:@[@"a", @1] options:2 error:NULL]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSData dataWithContentsOfURL:@[@"a", @1] options:2 error:NULL]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSMutableData *a = (id)[NSMutableData dataWithLength:3]; [a setData:@[@"a", @1]]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSDate *a = (id)[NSDate dateWithTimeIntervalSince1970:0]; printf("%lld\n", (long long)[a compare:@[@"a", @1]]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSDate *a = (id)[NSDate dateWithTimeIntervalSince1970:0]; printf("%lld\n", (long long)[a isEqualToDate:@[@"a", @1]]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSDate *a = (id)[NSDate dateWithTimeIntervalSince1970:0]; id r = [a laterDate:@[@"a", @1]]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSDate *a = (id)[NSDate alloc]; id r = [a initWithTimeInterval:2 sinceDate:@[@"a", @1]]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSDate dateWithTimeInterval:2 sinceDate:@[@"a", @1]]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSSortDescriptor *a = (id)[NSSortDescriptor sortDescriptorWithKey:@"a" ascending:YES]; printf("%lld\n", (long long)[a isEqual:@[@"a", @1]]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSPredicate *a = (id)[NSPredicate predicateWithFormat:@"self = 1"]; printf("%lld\n", (long long)[a evaluateWithObject:@[@"a", @1]]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSPredicate *a = (id)[NSPredicate predicateWithFormat:@"self = 1"]; printf("%lld\n", (long long)[a evaluateWithObject:@[@"a", @1] substitutionVariables:@[@"a", @1]]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSPredicate predicateWithFormat:@[@"a", @1]]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSRunLoop *a = (id)[NSRunLoop currentRunLoop]; [a addTimer:@[@"a", @1] forMode:@[@"a", @1]]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSRunLoop *a = (id)[NSRunLoop currentRunLoop]; [a performSelector:NULL target:@[@"a", @1] argument:@[@"a", @1] order:2 modes:@[@"a", @1]]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSOperationQueue *a = (id)[[NSOperationQueue alloc] init]; [a addOperation:@[@"a", @1]]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSOrderedSet *a = (id)[NSOrderedSet orderedSetWithObject:@1]; printf("%lld\n", (long long)[a isEqual:@[@"a", @1]]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSOrderedSet *a = (id)[NSOrderedSet orderedSetWithObject:@1]; printf("%lld\n", (long long)[a indexOfObject:@[@"a", @1]]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSOrderedSet *a = (id)[NSOrderedSet orderedSetWithObject:@1]; id r = [a objectsAtIndexes:@[@"a", @1]]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSOrderedSet *a = (id)[NSOrderedSet orderedSetWithObject:@1]; id r = [a valueForKey:@[@"a", @1]]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSOrderedSet *a = (id)[NSOrderedSet orderedSetWithObject:@1]; [a getObjects:NULL range:NSMakeRange(0, 2)]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSMutableOrderedSet *a = (id)[NSMutableOrderedSet orderedSetWithObject:@1]; [a insertObject:@[@"a", @1] atIndex:2]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSMutableOrderedSet *a = (id)[NSMutableOrderedSet orderedSetWithObject:@1]; [a setObject:@[@"a", @1] atIndexedSubscript:2]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSMutableOrderedSet *a = (id)[NSMutableOrderedSet orderedSetWithObject:@1]; [a removeObjectsAtIndexes:@[@"a", @1]]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSMutableOrderedSet *a = (id)[NSMutableOrderedSet orderedSetWithObject:@1]; [a insertObjects:@[@"a", @1] atIndexes:@[@"a", @1]]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSMutableOrderedSet *a = (id)[NSMutableOrderedSet orderedSetWithObject:@1]; [a setObject:@[@"a", @1] atIndex:2]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSUserDefaults *a = (id)[NSUserDefaults standardUserDefaults]; [a setObject:@[@"a", @1] forKey:@[@"a", @1]]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSUserDefaults *a = (id)[NSUserDefaults standardUserDefaults]; [a setDouble:2 forKey:@[@"a", @1]]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSUserDefaults *a = (id)[NSUserDefaults standardUserDefaults]; [a setBool:1 forKey:@[@"a", @1]]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSUUID *a = (id)[NSUUID alloc]; id r = [a initWithUUIDString:@[@"a", @1]]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSProcessInfo *a = (id)[NSProcessInfo processInfo]; [a setProcessName:@[@"a", @1]]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSDecimalNumber *a = (id)[NSDecimalNumber alloc]; id r = [a initWithString:@[@"a", @1]]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSDecimalNumber *a = (id)[NSDecimalNumber decimalNumberWithString:@"1.5"]; printf("%lld\n", (long long)[a isEqual:@[@"a", @1]]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSDecimalNumber *a = (id)[NSDecimalNumber decimalNumberWithString:@"1.5"]; id r = [a decimalNumberByRaisingToPower:2 withBehavior:@[@"a", @1]]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSDecimalNumber *a = (id)[NSDecimalNumber decimalNumberWithString:@"1.5"]; id r = [a decimalNumberByMultiplyingByPowerOf10:2 withBehavior:@[@"a", @1]]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSDecimalNumber *a = (id)[NSDecimalNumber decimalNumberWithString:@"1.5"]; id r = [a descriptionWithLocale:@[@"a", @1]]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSDecimalNumber decimalNumberWithString:@[@"a", @1] locale:@[@"a", @1]]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSJSONSerialization JSONObjectWithData:@[@"a", @1] options:2 error:NULL]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSFileHandle *a = (id)[[NSFileHandle alloc] init]; printf("%lld\n", (long long)[a writeData:@[@"a", @1] error:NULL]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSFileHandle fileHandleForWritingAtPath:@[@"a", @1]]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSFileHandle fileHandleForReadingFromURL:@[@"a", @1] error:NULL]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSFileHandle fileHandleForUpdatingURL:@[@"a", @1] error:NULL]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSScanner *a = (id)[NSScanner scannerWithString:@"12 ab"]; printf("%lld\n", (long long)[a scanString:@[@"a", @1] intoString:NULL]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSScanner *a = (id)[NSScanner scannerWithString:@"12 ab"]; printf("%lld\n", (long long)[a scanCharactersFromSet:@[@"a", @1] intoString:NULL]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSRegularExpression *a = (id)[NSRegularExpression regularExpressionWithPattern:@"a" options:0 error:NULL]; id r = [a matchesInString:@[@"a", @1] options:2 range:NSMakeRange(0, 2)]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSRegularExpression *a = (id)[NSRegularExpression regularExpressionWithPattern:@"a" options:0 error:NULL]; printf("%lld\n", (long long)[a numberOfMatchesInString:@[@"a", @1] options:2 range:NSMakeRange(0, 2)]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSRegularExpression *a = (id)[NSRegularExpression regularExpressionWithPattern:@"a" options:0 error:NULL]; id r = [a stringByReplacingMatchesInString:@[@"a", @1] options:2 range:NSMakeRange(0, 2) withTemplate:@[@"a", @1]]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSRegularExpression *a = (id)[NSRegularExpression regularExpressionWithPattern:@"a" options:0 error:NULL]; printf("%lld\n", (long long)[a replaceMatchesInString:@[@"a", @1] options:2 range:NSMakeRange(0, 2) withTemplate:@[@"a", @1]]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
} return 0; }
