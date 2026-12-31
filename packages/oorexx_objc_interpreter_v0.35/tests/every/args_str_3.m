#import <Foundation/Foundation.h>
#include <objc/runtime.h>
/* calls with arguments of the wrong kind, or none: what a program compiled with clang and gnustep-base prints */
static void P(id r) { printf("%s\n", r ? [[r description] UTF8String] : "nil"); }
int main(void) { @autoreleasepool {
  @try { id r = [NSURL fileURLWithPathComponents:@"b"]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSURLComponents *a = (id)[NSURLComponents alloc]; id r = [a initWithURL:@"b" resolvingAgainstBaseURL:1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { printf("%lld\n", (long long)[NSPropertyListSerialization propertyList:@"b" isValidForFormat:1]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSAttributedString *a = (id)[[NSAttributedString alloc] initWithString:@"abc"]; printf("%lld\n", (long long)[a isEqual:@"b"]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSAttributedString *a = (id)[[NSAttributedString alloc] initWithString:@"abc"]; id r = [a attribute:@"b" atIndex:1 longestEffectiveRange:NULL inRange:NSMakeRange(1, 1)]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSMutableAttributedString *a = (id)[[NSMutableAttributedString alloc] initWithString:@"abc"]; [a appendAttributedString:@"b"]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSMutableAttributedString *a = (id)[[NSMutableAttributedString alloc] initWithString:@"abc"]; [a replaceCharactersInRange:NSMakeRange(1, 1) withAttributedString:@"b"]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSBundle *a = (id)[NSBundle mainBundle]; id r = [a objectForInfoDictionaryKey:@"b"]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSBundle *a = (id)[NSBundle mainBundle]; id r = [a URLForResource:@"b" withExtension:@"b"]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSISO8601DateFormatter *a = (id)[[NSISO8601DateFormatter alloc] init]; id r = [a stringFromDate:@"b"]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSISO8601DateFormatter *a = (id)[[NSISO8601DateFormatter alloc] init]; id r = [a stringForObjectValue:@"b"]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSDateComponentsFormatter *a = (id)[[NSDateComponentsFormatter alloc] init]; id r = [a stringFromDate:@"b" toDate:@"b"]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSDateComponentsFormatter localizedStringFromDateComponents:@"b" unitsStyle:1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSFormatter *a = (id)[[NSFormatter alloc] init]; id r = [a stringForObjectValue:@"b"]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSFormatter *a = (id)[[NSFormatter alloc] init]; id r = [a editingStringForObjectValue:@"b"]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSUnit *a = (id)[[NSUnit alloc] init]; printf("%lld\n", (long long)[a isEqual:@"b"]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSMeasurement *a = (id)[[NSMeasurement alloc] initWithDoubleValue:1 unit:NSUnitLength.meters]; id r = [a measurementByConvertingToUnit:@"b"]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSMeasurement *a = (id)[[NSMeasurement alloc] initWithDoubleValue:1 unit:NSUnitLength.meters]; printf("%lld\n", (long long)[a isEqual:@"b"]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSRelativeDateTimeFormatter *a = (id)[[NSRelativeDateTimeFormatter alloc] init]; id r = [a localizedStringForDate:@"b" relativeToDate:@"b"]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSValueTransformer valueTransformerForName:@"b"]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSExpression expressionWithFormat:@"b" argumentArray:@"b"]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSExpression expressionForVariable:@"b"]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSExpression expressionForFunction:@"b" arguments:@"b"]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSExpression expressionForAggregate:@"b"]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSPointerArray *a = (id)[NSPointerArray strongObjectsPointerArray]; printf("%lld\n", (long long)[a isEqual:@"b"]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSDateInterval *a = (id)[NSDateInterval alloc]; id r = [a initWithStartDate:@"b" endDate:@"b"]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSDateInterval *a = (id)[[NSDateInterval alloc] init]; [a setEndDate:@"b"]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSDateInterval *a = (id)[[NSDateInterval alloc] init]; printf("%lld\n", (long long)[a isEqual:@"b"]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSInputStream *a = (id)[NSInputStream alloc]; id r = [a initWithURL:@"b"]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSInputStream inputStreamWithURL:@"b"]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSUndoManager *a = (id)[[NSUndoManager alloc] init]; id r = [a redoMenuTitleForUndoActionName:@"b"]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSProgress *a = (id)[NSProgress alloc]; id r = [a initWithParent:@"b" userInfo:@"b"]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSURLRequest *a = (id)[[NSURLRequest alloc] init]; printf("%lld\n", (long long)[a isEqual:@"b"]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSMutableURLRequest *a = (id)[[NSMutableURLRequest alloc] init]; [a setAllHTTPHeaderFields:@"b"]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSNotificationQueue *a = (id)[[NSNotificationQueue alloc] init]; [a enqueueNotification:@"b" postingStyle:1 coalesceMask:1 forModes:@"b"]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSCompoundPredicate andPredicateWithSubpredicates:@"b"]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSCompoundPredicate notPredicateWithSubpredicate:@"b"]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSMutableCharacterSet *a = (id)[NSMutableCharacterSet characterSetWithCharactersInString:@"a"]; [a formIntersectionWithCharacterSet:@"b"]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSObject *a = (id)[[NSObject alloc] init]; printf("%lld\n", (long long)[a isEqual:@"b"]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSObject *a = (id)[[NSObject alloc] init]; [a setValue:@"b" forKey:@"b"]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSObject *a = (id)[[NSObject alloc] init]; [a setValue:@"b" forKeyPath:@"b"]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSObject *a = (id)[[NSObject alloc] init]; [a setValue:@"b" forUndefinedKey:@"b"]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSObject *a = (id)[[NSObject alloc] init]; [a setNilValueForKey:@"b"]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSObject *a = (id)[[NSObject alloc] init]; printf("%lld\n", (long long)[a isNotEqualTo:@"b"]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { printf("%lld\n", (long long)[NSObject isEqual:@"b"]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { [NSObject cancelPreviousPerformRequestsWithTarget:@"b"]; puts("void"); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { printf("%lld\n", (long long)[NSObject automaticallyNotifiesObserversForKey:@"b"]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSString *a = (id)@"abc"; printf("%lld\n", (long long)[a isEqual:@"b"]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSString *a = (id)@"abc"; id r = [a stringByAppendingFormat:@"b"]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSString *a = (id)[NSString alloc]; id r = [a initWithString:@"b"]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSString *a = (id)@"abc"; printf("%lld\n", (long long)[a hasPrefix:@"b"]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSString *a = (id)@"abc"; printf("%lld\n", (long long)[a containsString:@"b"]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSString *a = (id)@"abc"; id r = [a stringByReplacingOccurrencesOfString:@"b" withString:@"b"]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSString *a = (id)@"abc"; printf("%lld\n", (long long)[a compare:@"b"]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSString *a = (id)@"abc"; id r = [a stringByAppendingPathComponent:@"b"]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSString *a = (id)@"abc"; P(NSStringFromRange([a rangeOfCharacterFromSet:@"b"])); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSString *a = (id)@"abc"; id r = [a stringByReplacingOccurrencesOfString:@"b" withString:@"b" options:1 range:NSMakeRange(1, 1)]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSString *a = (id)@"abc"; id r = [a componentsSeparatedByCharactersInSet:@"b"]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSString *a = (id)@"abc"; printf("%lld\n", (long long)[a localizedCompare:@"b"]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSString *a = (id)@"abc"; id r = [a stringByFoldingWithOptions:1 locale:@"b"]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSString *a = (id)@"abc"; id r = [a stringByAddingPercentEncodingWithAllowedCharacters:@"b"]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSString *a = (id)@"abc"; P(NSStringFromRange([a rangeOfCharacterFromSet:@"b" options:1 range:NSMakeRange(1, 1)])); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSString *a = (id)@"abc"; printf("%lld\n", (long long)[a compare:@"b" options:1 range:NSMakeRange(1, 1)]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSString stringWithFormat:@"b"]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSString pathWithComponents:@"b"]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSString stringWithContentsOfURL:@"b" usedEncoding:NULL error:NULL]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSMutableString *a = (id)[NSMutableString stringWithString:@"abc"]; [a appendString:@"b"]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSMutableString *a = (id)[NSMutableString stringWithString:@"abc"]; [a setString:@"b"]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSMutableString *a = (id)[NSMutableString stringWithString:@"abc"]; [a replaceCharactersInRange:NSMakeRange(1, 1) withString:@"b"]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSNumber *a = (id)@5; printf("%lld\n", (long long)[a isEqual:@"b"]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSArray *a = (id)@[@1,@2]; id r = [a filteredArrayUsingPredicate:@"b"]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSArray *a = (id)@[@1,@2]; id r = [a arrayByAddingObjectsFromArray:@"b"]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSArray *a = (id)@[@1,@2]; printf("%lld\n", (long long)[a indexOfObject:@"b"]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSArray *a = (id)@[@1,@2]; id r = [a componentsJoinedByString:@"b"]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSArray *a = (id)@[@1,@2]; printf("%lld\n", (long long)[a isEqual:@"b"]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSArray *a = (id)@[@1,@2]; printf("%lld\n", (long long)[a indexOfObjectIdenticalTo:@"b"]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSArray *a = (id)@[@1,@2]; id r = [a firstObjectCommonWithArray:@"b"]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSArray *a = (id)@[@1,@2]; id r = [a descriptionWithLocale:@"b"]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSArray arrayWithContentsOfFile:@"b"]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSArray arrayWithContentsOfURL:@"b"]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
} return 0; }
