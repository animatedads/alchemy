#import <Foundation/Foundation.h>
#include <objc/runtime.h>
/* calls with arguments of the wrong kind, or none: what a program compiled with clang and gnustep-base prints */
static void P(id r) { printf("%s\n", r ? [[r description] UTF8String] : "nil"); }
int main(void) { @autoreleasepool {
  @try { NSObject *a = (id)[[NSObject alloc] init]; [a setValue:@1 forKey:@1]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSObject *a = (id)[[NSObject alloc] init]; [a setValue:@1 forKeyPath:@1]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSObject *a = (id)[[NSObject alloc] init]; id r = [a mutableArrayValueForKey:@1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSObject *a = (id)[[NSObject alloc] init]; [a setNilValueForKey:@1]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSObject *a = (id)[[NSObject alloc] init]; printf("%lld\n", (long long)[a validateValue:NULL forKeyPath:@1 error:NULL]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSObject *a = (id)[[NSObject alloc] init]; id r = [a mutableSetValueForKeyPath:@1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSObject *a = (id)[[NSObject alloc] init]; printf("%lld\n", (long long)[a isNotEqualTo:@1]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { printf("%lld\n", (long long)[NSObject isEqual:@1]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { [NSObject cancelPreviousPerformRequestsWithTarget:@1]; puts("void"); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSObject keyPathsForValuesAffectingValueForKey:@1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { printf("%lld\n", (long long)[NSObject automaticallyNotifiesObserversForKey:@1]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSString *a = (id)@"abc"; printf("%lld\n", (long long)[a isEqual:@1]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSString *a = (id)@"abc"; id r = [a stringByAppendingFormat:@1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSString *a = (id)[NSString alloc]; id r = [a initWithString:@1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSString *a = (id)@"abc"; printf("%lld\n", (long long)[a hasPrefix:@1]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSString *a = (id)@"abc"; printf("%lld\n", (long long)[a containsString:@1]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSString *a = (id)@"abc"; id r = [a stringByReplacingOccurrencesOfString:@1 withString:@1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSString *a = (id)@"abc"; printf("%lld\n", (long long)[a compare:@1]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSString *a = (id)@"abc"; id r = [a stringByAppendingPathComponent:@1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSString *a = (id)@"abc"; P(NSStringFromRange([a rangeOfString:@1 options:1])); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSString *a = (id)@"abc"; P(NSStringFromRange([a rangeOfCharacterFromSet:@1])); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSString *a = (id)@"abc"; id r = [a stringByReplacingOccurrencesOfString:@1 withString:@1 options:1 range:NSMakeRange(0, 1)]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSString *a = (id)@"abc"; id r = [a componentsSeparatedByCharactersInSet:@1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSString *a = (id)@"abc"; printf("%lld\n", (long long)[a localizedCompare:@1]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSString *a = (id)@"abc"; id r = [a commonPrefixWithString:@1 options:1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSString *a = (id)@"abc"; id r = [a stringByFoldingWithOptions:1 locale:@1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSString *a = (id)@"abc"; id r = [a stringByAddingPercentEncodingWithAllowedCharacters:@1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSString *a = (id)[NSString alloc]; id r = [a initWithContentsOfFile:@1 usedEncoding:NULL error:NULL]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSString *a = (id)@"abc"; P(NSStringFromRange([a rangeOfCharacterFromSet:@1 options:1 range:NSMakeRange(0, 1)])); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSString *a = (id)@"abc"; printf("%lld\n", (long long)[a compare:@1 options:1 range:NSMakeRange(0, 1)]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSString stringWithFormat:@1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSString stringWithContentsOfFile:@1 encoding:1 error:NULL]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSString pathWithComponents:@1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSString stringWithContentsOfFile:@1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSString stringWithContentsOfURL:@1 usedEncoding:NULL error:NULL]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSMutableString *a = (id)[NSMutableString stringWithString:@"abc"]; [a appendString:@1]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSMutableString *a = (id)[NSMutableString stringWithString:@"abc"]; [a setString:@1]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSMutableString *a = (id)[NSMutableString stringWithString:@"abc"]; [a replaceCharactersInRange:NSMakeRange(0, 1) withString:@1]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSNumber *a = (id)@5; printf("%lld\n", (long long)[a isEqual:@1]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSArray *a = (id)@[@1,@2]; id r = [a filteredArrayUsingPredicate:@1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSArray *a = (id)@[@1,@2]; id r = [a arrayByAddingObjectsFromArray:@1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSArray *a = (id)@[@1,@2]; printf("%lld\n", (long long)[a indexOfObject:@1]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSArray *a = (id)@[@1,@2]; id r = [a componentsJoinedByString:@1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSArray *a = (id)@[@1,@2]; printf("%lld\n", (long long)[a isEqual:@1]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSArray *a = (id)@[@1,@2]; id r = [a valueForKeyPath:@1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSArray *a = (id)@[@1,@2]; id r = [a firstObjectCommonWithArray:@1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSArray *a = (id)@[@1,@2]; id r = [a descriptionWithLocale:@1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSArray arrayWithContentsOfFile:@1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSArray arrayWithContentsOfURL:@1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSMutableArray *a = (id)[NSMutableArray arrayWithObjects:@1,@2,nil]; [a filterUsingPredicate:@1]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSMutableArray *a = (id)[NSMutableArray arrayWithObjects:@1,@2,nil]; [a addObjectsFromArray:@1]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSMutableArray *a = (id)[NSMutableArray arrayWithObjects:@1,@2,nil]; [a setArray:@1]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSMutableArray *a = (id)[NSMutableArray arrayWithObjects:@1,@2,nil]; [a replaceObjectsInRange:NSMakeRange(0, 1) withObjectsFromArray:@1]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSDictionary *a = (id)@{@"a":@1}; id r = [a objectForKey:@1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSDictionary *a = (id)@{@"a":@1}; id r = [a objectsForKeys:@1 notFoundMarker:@1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSDictionary *a = (id)[NSDictionary alloc]; id r = [a initWithContentsOfFile:@1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSDictionary *a = (id)[NSDictionary alloc]; id r = [a initWithContentsOfURL:@1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSDictionary *a = (id)@{@"a":@1}; id r = [a descriptionWithLocale:@1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSDictionary dictionaryWithObjects:@1 forKeys:@1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSMutableDictionary *a = (id)[NSMutableDictionary dictionaryWithObject:@1 forKey:@"a"]; [a addEntriesFromDictionary:@1]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSMutableDictionary *a = (id)[NSMutableDictionary dictionaryWithObject:@1 forKey:@"a"]; [a removeObjectsForKeys:@1]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSSet *a = (id)[NSSet setWithObject:@1]; printf("%lld\n", (long long)[a isSubsetOfSet:@1]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSSet *a = (id)[NSSet setWithObject:@1]; id r = [a member:@1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSSet *a = (id)[NSSet setWithObject:@1]; printf("%lld\n", (long long)[a isEqual:@1]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSSet *a = (id)[NSSet alloc]; id r = [a initWithArray:@1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSSet *a = (id)[NSSet setWithObject:@1]; id r = [a setByAddingObjectsFromArray:@1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSSet *a = (id)[NSSet setWithObject:@1]; id r = [a filteredSetUsingPredicate:@1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSSet *a = (id)[NSSet setWithObject:@1]; id r = [a sortedArrayUsingDescriptors:@1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSSet *a = (id)[NSSet alloc]; id r = [a initWithSet:@1 copyItems:1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSSet setWithArray:@1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSMutableSet *a = (id)[NSMutableSet setWithObject:@1]; [a unionSet:@1]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSMutableSet *a = (id)[NSMutableSet setWithObject:@1]; [a intersectSet:@1]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSMutableSet *a = (id)[NSMutableSet setWithObject:@1]; [a setSet:@1]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSCharacterSet *a = (id)[NSCharacterSet decimalDigitCharacterSet]; printf("%lld\n", (long long)[a isSupersetOfSet:@1]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSCharacterSet characterSetWithCharactersInString:@1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSValue *a = (id)[NSValue valueWithRange:NSMakeRange(1,2)]; printf("%lld\n", (long long)[a isEqualToValue:@1]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSData *a = (id)[NSData alloc]; id r = [a initWithContentsOfFile:@1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSData *a = (id)[NSData alloc]; id r = [a initWithBase64EncodedString:@1 options:1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSData *a = (id)[@"abc" dataUsingEncoding:4]; P(NSStringFromRange([a rangeOfData:@1 options:1 range:NSMakeRange(0, 1)])); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSData *a = (id)[NSData alloc]; id r = [a initWithContentsOfURL:@1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
} return 0; }
