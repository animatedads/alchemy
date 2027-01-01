#import <Foundation/Foundation.h>
#include <objc/runtime.h>
/* calls with arguments of the wrong kind, or none: what a program compiled with clang and gnustep-base prints */
static void P(id r) { printf("%s\n", r ? [[r description] UTF8String] : "nil"); }
int main(void) { @autoreleasepool {
  @try { NSCalendar *a = (id)[NSCalendar calendarWithIdentifier:NSCalendarIdentifierGregorian]; [a getEra:NULL year:NULL month:NULL day:NULL fromDate:@1]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSDateComponents *a = (id)[[NSDateComponents alloc] init]; printf("%lld\n", (long long)[a isEqual:@1]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSOperation *a = (id)[[NSOperation alloc] init]; [a addDependency:@1]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSKeyedArchiver *a = (id)[[NSKeyedArchiver alloc] init]; printf("%lld\n", (long long)[a containsValueForKey:@1]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSKeyedUnarchiver *a = (id)[[NSKeyedUnarchiver alloc] init]; printf("%lld\n", (long long)[a decodeIntegerForKey:@1]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSKeyedUnarchiver *a = (id)[[NSKeyedUnarchiver alloc] init]; printf("%lld\n", (long long)[a decodeInt64ForKey:@1]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSKeyedUnarchiver *a = (id)[[NSKeyedUnarchiver alloc] init]; printf("%.6g\n", (double)[a decodeFloatForKey:@1]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSKeyedUnarchiver *a = (id)[[NSKeyedUnarchiver alloc] init]; printf("%lld\n", (long long)[a containsValueForKey:@1]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSKeyedUnarchiver *a = (id)[[NSKeyedUnarchiver alloc] init]; [a setClass:Nil forClassName:@1]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSKeyedUnarchiver unarchivedArrayOfObjectsOfClass:Nil fromData:@1 error:NULL]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSKeyedUnarchiver unarchivedDictionaryWithKeysOfClass:Nil objectsOfClass:Nil fromData:@1 error:NULL]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSMapTable *a = (id)[NSMapTable strongToStrongObjectsMapTable]; id r = [a objectForKey:@1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSHashTable *a = (id)[NSHashTable weakObjectsHashTable]; id r = [a member:@1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSHashTable *a = (id)[NSHashTable weakObjectsHashTable]; [a unionHashTable:@1]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSHashTable *a = (id)[NSHashTable weakObjectsHashTable]; printf("%lld\n", (long long)[a isSubsetOfHashTable:@1]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSURL *a = (id)[NSURL alloc]; id r = [a initFileURLWithPath:@1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSURL *a = (id)[NSURL URLWithString:@"http://a.b/c"]; id r = [a URLByAppendingPathComponent:@1 isDirectory:1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSURL *a = (id)[NSURL URLWithString:@"http://a.b/c"]; printf("%lld\n", (long long)[a isEqual:@1]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSURL *a = (id)[NSURL alloc]; id r = [a initWithScheme:@1 host:@1 path:@1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSURL URLWithString:@1 relativeToURL:@1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSURL fileURLWithPath:@1 isDirectory:1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSURL fileURLWithPath:@1 relativeToURL:@1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSURLComponents *a = (id)[NSURLComponents componentsWithString:@"http://a.b"]; [a setQuery:@1]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSURLComponents *a = (id)[NSURLComponents componentsWithString:@"http://a.b"]; [a setUser:@1]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSURLComponents *a = (id)[NSURLComponents componentsWithString:@"http://a.b"]; [a setPercentEncodedQuery:@1]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSURLComponents componentsWithURL:@1 resolvingAgainstBaseURL:1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSURLQueryItem *a = (id)[NSURLQueryItem queryItemWithName:@"a" value:@"b"]; printf("%lld\n", (long long)[a isEqual:@1]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSAttributedString *a = (id)[NSAttributedString alloc]; id r = [a initWithString:@1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSAttributedString *a = (id)[NSAttributedString alloc]; id r = [a initWithAttributedString:@1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSMutableAttributedString *a = (id)[[NSMutableAttributedString alloc] initWithString:@"abc"]; [a addAttributes:@1 range:NSMakeRange(0, 1)]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSMutableAttributedString *a = (id)[[NSMutableAttributedString alloc] initWithString:@"abc"]; [a setAttributes:@1 range:NSMakeRange(0, 1)]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSMutableAttributedString *a = (id)[[NSMutableAttributedString alloc] initWithString:@"abc"]; [a replaceCharactersInRange:NSMakeRange(0, 1) withString:@1]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSMutableAttributedString *a = (id)[[NSMutableAttributedString alloc] initWithString:@"abc"]; [a insertAttributedString:@1 atIndex:1]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSMutableAttributedString *a = (id)[[NSMutableAttributedString alloc] initWithString:@"abc"]; [a setAttributedString:@1]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSBundle *a = (id)[NSBundle mainBundle]; id r = [a pathForResource:@1 ofType:@1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSBundle *a = (id)[NSBundle mainBundle]; id r = [a localizedStringForKey:@1 value:@1 table:@1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSBundle bundleWithPath:@1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSISO8601DateFormatter *a = (id)[[NSISO8601DateFormatter alloc] init]; id r = [a dateFromString:@1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSISO8601DateFormatter *a = (id)[[NSISO8601DateFormatter alloc] init]; printf("%lld\n", (long long)[a getObjectValue:NULL forString:@1 errorDescription:NULL]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSIndexPath *a = (id)[NSIndexPath indexPathWithIndex:3]; printf("%lld\n", (long long)[a isEqual:@1]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
} return 0; }
