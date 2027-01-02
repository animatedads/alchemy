#import <Foundation/Foundation.h>
#include <objc/runtime.h>
/* calls with arguments of the wrong kind, or none: what a program compiled with clang and gnustep-base prints */
static void P(id r) { printf("%s\n", r ? [[r description] UTF8String] : "nil"); }
int main(void) { @autoreleasepool {
  @try { id r = [NSURL fileURLWithPath:@[@"a", @1]]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSURLComponents *a = (id)[NSURLComponents alloc]; id r = [a initWithString:@[@"a", @1]]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSURLComponents *a = (id)[NSURLComponents componentsWithString:@"http://a.b"]; [a setHost:@[@"a", @1]]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSURLComponents *a = (id)[NSURLComponents componentsWithString:@"http://a.b"]; [a setPath:@[@"a", @1]]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSURLComponents *a = (id)[NSURLComponents componentsWithString:@"http://a.b"]; [a setFragment:@[@"a", @1]]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSURLComponents *a = (id)[NSURLComponents componentsWithString:@"http://a.b"]; [a setPassword:@[@"a", @1]]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSURLComponents *a = (id)[NSURLComponents alloc]; id r = [a initWithURL:@[@"a", @1] resolvingAgainstBaseURL:1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSURLComponents *a = (id)[NSURLComponents componentsWithString:@"http://a.b"]; [a setPercentEncodedQueryItems:@[@"a", @1]]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSURLComponents componentsWithString:@[@"a", @1]]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSAttributedString *a = (id)[NSAttributedString alloc]; id r = [a initWithString:@[@"a", @1] attributes:@[@"a", @1]]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSAttributedString *a = (id)[[NSAttributedString alloc] initWithString:@"abc"]; printf("%lld\n", (long long)[a isEqual:@[@"a", @1]]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSMutableAttributedString *a = (id)[[NSMutableAttributedString alloc] initWithString:@"abc"]; [a appendAttributedString:@[@"a", @1]]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSMutableAttributedString *a = (id)[[NSMutableAttributedString alloc] initWithString:@"abc"]; [a replaceCharactersInRange:NSMakeRange(0, 2) withAttributedString:@[@"a", @1]]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSBundle *a = (id)[NSBundle mainBundle]; id r = [a URLForResource:@[@"a", @1] withExtension:@[@"a", @1]]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSISO8601DateFormatter *a = (id)[[NSISO8601DateFormatter alloc] init]; id r = [a stringFromDate:@[@"a", @1]]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSISO8601DateFormatter *a = (id)[[NSISO8601DateFormatter alloc] init]; id r = [a stringForObjectValue:@[@"a", @1]]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSDateComponentsFormatter *a = (id)[[NSDateComponentsFormatter alloc] init]; id r = [a stringFromDate:@[@"a", @1] toDate:@[@"a", @1]]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSDateComponentsFormatter localizedStringFromDateComponents:@[@"a", @1] unitsStyle:2]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSFormatter *a = (id)[[NSFormatter alloc] init]; id r = [a stringForObjectValue:@[@"a", @1]]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSFormatter *a = (id)[[NSFormatter alloc] init]; id r = [a editingStringForObjectValue:@[@"a", @1]]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSUnit *a = (id)[[NSUnit alloc] init]; printf("%lld\n", (long long)[a isEqual:@[@"a", @1]]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSMeasurement *a = (id)[[NSMeasurement alloc] initWithDoubleValue:1 unit:NSUnitLength.meters]; id r = [a measurementByConvertingToUnit:@[@"a", @1]]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSMeasurement *a = (id)[[NSMeasurement alloc] initWithDoubleValue:1 unit:NSUnitLength.meters]; printf("%lld\n", (long long)[a isEqual:@[@"a", @1]]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSRelativeDateTimeFormatter *a = (id)[[NSRelativeDateTimeFormatter alloc] init]; id r = [a localizedStringForDate:@[@"a", @1] relativeToDate:@[@"a", @1]]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSValueTransformer valueTransformerForName:@[@"a", @1]]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSExpression expressionForFunction:@[@"a", @1] arguments:@[@"a", @1]]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSPointerArray *a = (id)[NSPointerArray strongObjectsPointerArray]; printf("%lld\n", (long long)[a isEqual:@[@"a", @1]]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSDateInterval *a = (id)[NSDateInterval alloc]; id r = [a initWithStartDate:@[@"a", @1] endDate:@[@"a", @1]]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSDateInterval *a = (id)[[NSDateInterval alloc] init]; [a setEndDate:@[@"a", @1]]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSDateInterval *a = (id)[[NSDateInterval alloc] init]; printf("%lld\n", (long long)[a isEqual:@[@"a", @1]]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSInputStream *a = (id)[NSInputStream alloc]; id r = [a initWithURL:@[@"a", @1]]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSInputStream inputStreamWithURL:@[@"a", @1]]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSProgress *a = (id)[NSProgress alloc]; id r = [a initWithParent:@[@"a", @1] userInfo:@[@"a", @1]]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSURLRequest *a = (id)[[NSURLRequest alloc] init]; printf("%lld\n", (long long)[a isEqual:@[@"a", @1]]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSMutableURLRequest *a = (id)[[NSMutableURLRequest alloc] init]; [a setAllHTTPHeaderFields:@[@"a", @1]]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSMutableURLRequest *a = (id)[[NSMutableURLRequest alloc] init]; [a addValue:@[@"a", @1] forHTTPHeaderField:@[@"a", @1]]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSNotificationQueue *a = (id)[[NSNotificationQueue alloc] init]; [a enqueueNotification:@[@"a", @1] postingStyle:2 coalesceMask:2 forModes:@[@"a", @1]]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSCompoundPredicate notPredicateWithSubpredicate:@[@"a", @1]]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSMutableCharacterSet *a = (id)[NSMutableCharacterSet characterSetWithCharactersInString:@"a"]; [a removeCharactersInString:@[@"a", @1]]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSMutableCharacterSet *a = (id)[NSMutableCharacterSet characterSetWithCharactersInString:@"a"]; [a formIntersectionWithCharacterSet:@[@"a", @1]]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSObject *a = (id)[[NSObject alloc] init]; [a addObserver:@[@"a", @1] forKeyPath:@[@"a", @1] options:2 context:NULL]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSObject *a = (id)[[NSObject alloc] init]; [a removeObserver:@[@"a", @1] forKeyPath:@[@"a", @1] context:NULL]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSObject *a = (id)[[NSObject alloc] init]; printf("%lld\n", (long long)[a isEqual:@[@"a", @1]]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSObject *a = (id)[[NSObject alloc] init]; [a setValue:@[@"a", @1] forKey:@[@"a", @1]]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSObject *a = (id)[[NSObject alloc] init]; [a setValue:@[@"a", @1] forKeyPath:@[@"a", @1]]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSObject *a = (id)[[NSObject alloc] init]; id r = [a mutableArrayValueForKey:@[@"a", @1]]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSObject *a = (id)[[NSObject alloc] init]; [a setNilValueForKey:@[@"a", @1]]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSObject *a = (id)[[NSObject alloc] init]; printf("%lld\n", (long long)[a validateValue:NULL forKeyPath:@[@"a", @1] error:NULL]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSObject *a = (id)[[NSObject alloc] init]; id r = [a mutableSetValueForKeyPath:@[@"a", @1]]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSObject *a = (id)[[NSObject alloc] init]; printf("%lld\n", (long long)[a isNotEqualTo:@[@"a", @1]]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { printf("%lld\n", (long long)[NSObject isEqual:@[@"a", @1]]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { [NSObject cancelPreviousPerformRequestsWithTarget:@[@"a", @1]]; puts("void"); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSObject keyPathsForValuesAffectingValueForKey:@[@"a", @1]]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { printf("%lld\n", (long long)[NSObject automaticallyNotifiesObserversForKey:@[@"a", @1]]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSString *a = (id)@"abc"; printf("%lld\n", (long long)[a isEqual:@[@"a", @1]]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSString *a = (id)@"abc"; id r = [a stringByAppendingFormat:@[@"a", @1]]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSString *a = (id)[NSString alloc]; id r = [a initWithString:@[@"a", @1]]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSString *a = (id)@"abc"; printf("%lld\n", (long long)[a hasPrefix:@[@"a", @1]]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSString *a = (id)@"abc"; printf("%lld\n", (long long)[a containsString:@[@"a", @1]]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSString *a = (id)@"abc"; id r = [a stringByReplacingOccurrencesOfString:@[@"a", @1] withString:@[@"a", @1]]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSString *a = (id)@"abc"; printf("%lld\n", (long long)[a compare:@[@"a", @1]]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSString *a = (id)@"abc"; id r = [a stringByAppendingPathComponent:@[@"a", @1]]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSString *a = (id)@"abc"; P(NSStringFromRange([a rangeOfString:@[@"a", @1] options:2])); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSString *a = (id)@"abc"; P(NSStringFromRange([a rangeOfCharacterFromSet:@[@"a", @1]])); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSString *a = (id)@"abc"; id r = [a stringByReplacingOccurrencesOfString:@[@"a", @1] withString:@[@"a", @1] options:2 range:NSMakeRange(0, 2)]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSString *a = (id)@"abc"; id r = [a componentsSeparatedByCharactersInSet:@[@"a", @1]]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSString *a = (id)@"abc"; printf("%lld\n", (long long)[a localizedCompare:@[@"a", @1]]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSString *a = (id)@"abc"; id r = [a commonPrefixWithString:@[@"a", @1] options:2]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSString *a = (id)@"abc"; id r = [a stringByFoldingWithOptions:2 locale:@[@"a", @1]]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSString *a = (id)@"abc"; id r = [a stringByAddingPercentEncodingWithAllowedCharacters:@[@"a", @1]]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSString *a = (id)[NSString alloc]; id r = [a initWithContentsOfFile:@[@"a", @1] usedEncoding:NULL error:NULL]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSString *a = (id)@"abc"; P(NSStringFromRange([a rangeOfCharacterFromSet:@[@"a", @1] options:2 range:NSMakeRange(0, 2)])); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSString *a = (id)@"abc"; printf("%lld\n", (long long)[a compare:@[@"a", @1] options:2 range:NSMakeRange(0, 2)]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSString stringWithFormat:@[@"a", @1]]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSString stringWithContentsOfFile:@[@"a", @1] encoding:2 error:NULL]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSString stringWithContentsOfFile:@[@"a", @1]]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSString stringWithContentsOfURL:@[@"a", @1] usedEncoding:NULL error:NULL]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSMutableString *a = (id)[NSMutableString stringWithString:@"abc"]; [a appendString:@[@"a", @1]]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSMutableString *a = (id)[NSMutableString stringWithString:@"abc"]; [a setString:@[@"a", @1]]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSMutableString *a = (id)[NSMutableString stringWithString:@"abc"]; [a replaceCharactersInRange:NSMakeRange(0, 2) withString:@[@"a", @1]]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
} return 0; }
