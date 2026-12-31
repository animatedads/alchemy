#import <Foundation/Foundation.h>
#include <objc/runtime.h>
/* calls with arguments of the wrong kind, or none: what a program compiled with clang and gnustep-base prints */
static void P(id r) { printf("%s\n", r ? [[r description] UTF8String] : "nil"); }
int main(void) { @autoreleasepool {
  @try { id r = [NSRegularExpression regularExpressionWithPattern:@1 options:1 error:NULL]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSTimeZone *a = (id)[NSTimeZone alloc]; id r = [a initWithName:@1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSTimeZone *a = (id)[NSTimeZone timeZoneForSecondsFromGMT:0]; printf("%.6g\n", (double)[a daylightSavingTimeOffsetForDate:@1]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSLocale *a = (id)[NSLocale alloc]; id r = [a initWithLocaleIdentifier:@1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSLocale canonicalLocaleIdentifierFromString:@1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSDateFormatter *a = (id)[[NSDateFormatter alloc] init]; [a setTimeZone:@1]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSDateFormatter *a = (id)[[NSDateFormatter alloc] init]; id r = [a stringFromDate:@1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSDateFormatter *a = (id)[[NSDateFormatter alloc] init]; printf("%lld\n", (long long)[a getObjectValue:NULL forString:@1 errorDescription:NULL]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSDateFormatter dateFormatFromTemplate:@1 options:1 locale:@1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSCalendar *a = (id)[NSCalendar calendarWithIdentifier:NSCalendarIdentifierGregorian]; id r = [a dateFromComponents:@1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSCalendar *a = (id)[NSCalendar calendarWithIdentifier:NSCalendarIdentifierGregorian]; printf("%lld\n", (long long)[a component:1 fromDate:@1]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSCalendar *a = (id)[NSCalendar calendarWithIdentifier:NSCalendarIdentifierGregorian]; id r = [a dateByAddingComponents:@1 toDate:@1 options:1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSCalendar *a = (id)[NSCalendar calendarWithIdentifier:NSCalendarIdentifierGregorian]; [a getHour:NULL minute:NULL second:NULL nanosecond:NULL fromDate:@1]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSCalendar *a = (id)[NSCalendar calendarWithIdentifier:NSCalendarIdentifierGregorian]; printf("%lld\n", (long long)[a isEqual:@1]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSKeyedArchiver *a = (id)[[NSKeyedArchiver alloc] init]; [a setClassName:@1 forClass:Nil]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSKeyedUnarchiver *a = (id)[[NSKeyedUnarchiver alloc] init]; printf("%lld\n", (long long)[a decodeIntForKey:@1]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSKeyedUnarchiver *a = (id)[[NSKeyedUnarchiver alloc] init]; printf("%lld\n", (long long)[a decodeInt32ForKey:@1]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSKeyedUnarchiver *a = (id)[[NSKeyedUnarchiver alloc] init]; printf("%.6g\n", (double)[a decodeDoubleForKey:@1]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSKeyedUnarchiver *a = (id)[[NSKeyedUnarchiver alloc] init]; printf("%lld\n", (long long)[a decodeBoolForKey:@1]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSKeyedUnarchiver *a = (id)[[NSKeyedUnarchiver alloc] init]; Class r = [a classForClassName:@1]; printf("%s\n", r ? class_getName(r) : "Nil"); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSKeyedUnarchiver unarchivedObjectOfClass:Nil fromData:@1 error:NULL]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSKeyedUnarchiver unarchiveObjectWithFile:@1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSKeyedUnarchiver unarchivedArrayOfObjectsOfClasses:@1 fromData:@1 error:NULL]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSKeyedUnarchiver unarchivedDictionaryWithKeysOfClasses:@1 objectsOfClasses:@1 fromData:@1 error:NULL]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSCache *a = (id)[[NSCache alloc] init]; id r = [a objectForKey:@1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSHashTable *a = (id)[NSHashTable weakObjectsHashTable]; printf("%lld\n", (long long)[a containsObject:@1]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSHashTable *a = (id)[NSHashTable weakObjectsHashTable]; printf("%lld\n", (long long)[a intersectsHashTable:@1]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSHashTable *a = (id)[NSHashTable weakObjectsHashTable]; printf("%lld\n", (long long)[a isEqualToHashTable:@1]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSHashTable *a = (id)[NSHashTable weakObjectsHashTable]; printf("%lld\n", (long long)[a isEqual:@1]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSURL *a = (id)[NSURL alloc]; id r = [a initWithString:@1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSURL *a = (id)[NSURL URLWithString:@"http://a.b/c"]; id r = [a URLByAppendingPathComponent:@1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSURL *a = (id)[NSURL URLWithString:@"http://a.b/c"]; id r = [a URLByAppendingPathExtension:@1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSURL *a = (id)[NSURL alloc]; id r = [a initWithString:@1 relativeToURL:@1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSURL *a = (id)[NSURL URLWithString:@"http://a.b/c"]; printf("%lld\n", (long long)[a checkResourceIsReachableAndReturnError:NULL]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSURL URLWithString:@1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSURL fileURLWithPath:@1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSURL fileURLWithPathComponents:@1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSURLComponents *a = (id)[NSURLComponents alloc]; id r = [a initWithString:@1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSURLComponents *a = (id)[NSURLComponents componentsWithString:@"http://a.b"]; [a setHost:@1]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSURLComponents *a = (id)[NSURLComponents componentsWithString:@"http://a.b"]; [a setPath:@1]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSURLComponents *a = (id)[NSURLComponents componentsWithString:@"http://a.b"]; [a setFragment:@1]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSURLComponents *a = (id)[NSURLComponents componentsWithString:@"http://a.b"]; [a setPassword:@1]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSURLComponents *a = (id)[NSURLComponents alloc]; id r = [a initWithURL:@1 resolvingAgainstBaseURL:1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSURLComponents componentsWithString:@1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSAttributedString *a = (id)[NSAttributedString alloc]; id r = [a initWithString:@1 attributes:@1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSAttributedString *a = (id)[[NSAttributedString alloc] initWithString:@"abc"]; printf("%lld\n", (long long)[a isEqual:@1]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSMutableAttributedString *a = (id)[[NSMutableAttributedString alloc] initWithString:@"abc"]; [a appendAttributedString:@1]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSMutableAttributedString *a = (id)[[NSMutableAttributedString alloc] initWithString:@"abc"]; [a replaceCharactersInRange:NSMakeRange(0, 1) withAttributedString:@1]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSBundle *a = (id)[NSBundle mainBundle]; id r = [a URLForResource:@1 withExtension:@1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSISO8601DateFormatter *a = (id)[[NSISO8601DateFormatter alloc] init]; id r = [a stringFromDate:@1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSISO8601DateFormatter *a = (id)[[NSISO8601DateFormatter alloc] init]; id r = [a stringForObjectValue:@1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSDateComponentsFormatter *a = (id)[[NSDateComponentsFormatter alloc] init]; id r = [a stringFromDate:@1 toDate:@1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSDateComponentsFormatter localizedStringFromDateComponents:@1 unitsStyle:1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSFormatter *a = (id)[[NSFormatter alloc] init]; id r = [a stringForObjectValue:@1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSFormatter *a = (id)[[NSFormatter alloc] init]; id r = [a editingStringForObjectValue:@1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSUnit *a = (id)[[NSUnit alloc] init]; printf("%lld\n", (long long)[a isEqual:@1]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSMeasurement *a = (id)[[NSMeasurement alloc] initWithDoubleValue:1 unit:NSUnitLength.meters]; id r = [a measurementByConvertingToUnit:@1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSMeasurement *a = (id)[[NSMeasurement alloc] initWithDoubleValue:1 unit:NSUnitLength.meters]; printf("%lld\n", (long long)[a isEqual:@1]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSRelativeDateTimeFormatter *a = (id)[[NSRelativeDateTimeFormatter alloc] init]; id r = [a localizedStringForDate:@1 relativeToDate:@1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSValueTransformer valueTransformerForName:@1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSExpression expressionForFunction:@1 arguments:@1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSExpression expressionForAggregate:@1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSPointerArray *a = (id)[NSPointerArray strongObjectsPointerArray]; printf("%lld\n", (long long)[a isEqual:@1]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSDateInterval *a = (id)[NSDateInterval alloc]; id r = [a initWithStartDate:@1 endDate:@1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSDateInterval *a = (id)[[NSDateInterval alloc] init]; [a setEndDate:@1]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSDateInterval *a = (id)[[NSDateInterval alloc] init]; printf("%lld\n", (long long)[a isEqual:@1]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSInputStream *a = (id)[NSInputStream alloc]; id r = [a initWithURL:@1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSInputStream inputStreamWithURL:@1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSProgress *a = (id)[NSProgress alloc]; id r = [a initWithParent:@1 userInfo:@1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSURLRequest *a = (id)[[NSURLRequest alloc] init]; printf("%lld\n", (long long)[a isEqual:@1]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSMutableURLRequest *a = (id)[[NSMutableURLRequest alloc] init]; [a setAllHTTPHeaderFields:@1]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSMutableURLRequest *a = (id)[[NSMutableURLRequest alloc] init]; [a addValue:@1 forHTTPHeaderField:@1]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSNotificationQueue *a = (id)[[NSNotificationQueue alloc] init]; [a enqueueNotification:@1 postingStyle:1 coalesceMask:1 forModes:@1]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSCompoundPredicate andPredicateWithSubpredicates:@1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSCompoundPredicate notPredicateWithSubpredicate:@1]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSMutableCharacterSet *a = (id)[NSMutableCharacterSet characterSetWithCharactersInString:@"a"]; [a removeCharactersInString:@1]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSMutableCharacterSet *a = (id)[NSMutableCharacterSet characterSetWithCharactersInString:@"a"]; [a formIntersectionWithCharacterSet:@1]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSObject *a = (id)[[NSObject alloc] init]; [a addObserver:@1 forKeyPath:@1 options:1 context:NULL]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSObject *a = (id)[[NSObject alloc] init]; [a removeObserver:@1 forKeyPath:@1 context:NULL]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSObject *a = (id)[[NSObject alloc] init]; printf("%lld\n", (long long)[a isEqual:@1]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
} return 0; }
