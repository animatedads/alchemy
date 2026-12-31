#import <Foundation/Foundation.h>
#include <objc/runtime.h>
/* calls with arguments of the wrong kind, or none: what a program compiled with clang and gnustep-base prints */
static void P(id r) { printf("%s\n", r ? [[r description] UTF8String] : "nil"); }
int main(void) { @autoreleasepool {
  @try { id r = [NSKeyedUnarchiver unarchivedDictionaryWithKeysOfClasses:nil objectsOfClasses:nil fromData:nil error:NULL]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSCache *a = (id)[[NSCache alloc] init]; id r = [a objectForKey:nil]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSHashTable *a = (id)[NSHashTable weakObjectsHashTable]; printf("%lld\n", (long long)[a containsObject:nil]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSHashTable *a = (id)[NSHashTable weakObjectsHashTable]; printf("%lld\n", (long long)[a intersectsHashTable:nil]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSHashTable *a = (id)[NSHashTable weakObjectsHashTable]; printf("%lld\n", (long long)[a isEqual:nil]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSURL *a = (id)[NSURL URLWithString:@"http://a.b/c"]; printf("%lld\n", (long long)[a checkResourceIsReachableAndReturnError:NULL]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSURL fileURLWithPath:nil]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSPropertyListSerialization propertyListFromData:nil mutabilityOption:0 format:NULL errorDescription:NULL]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSAttributedString *a = (id)[NSAttributedString alloc]; id r = [a initWithString:nil attributes:nil]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSAttributedString *a = (id)[[NSAttributedString alloc] initWithString:@"abc"]; printf("%lld\n", (long long)[a isEqual:nil]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSBundle *a = (id)[NSBundle mainBundle]; id r = [a objectForInfoDictionaryKey:nil]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSBundle *a = (id)[NSBundle mainBundle]; id r = [a URLForResource:nil withExtension:nil]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSISO8601DateFormatter *a = (id)[[NSISO8601DateFormatter alloc] init]; id r = [a stringForObjectValue:nil]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSIndexPath *a = (id)[NSIndexPath indexPathWithIndex:3]; printf("%lld\n", (long long)[a indexAtPosition:0]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSDecimalNumberHandler *a = (id)[[NSDecimalNumberHandler alloc] init]; id r = [a exceptionDuringOperation:NULL error:0 leftOperand:nil rightOperand:nil]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSFormatter *a = (id)[[NSFormatter alloc] init]; id r = [a stringForObjectValue:nil]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSFormatter *a = (id)[[NSFormatter alloc] init]; id r = [a editingStringForObjectValue:nil]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSFormatter *a = (id)[[NSFormatter alloc] init]; id r = [a attributedStringForObjectValue:nil withDefaultAttributes:nil]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSUnit *a = (id)[[NSUnit alloc] init]; printf("%lld\n", (long long)[a isEqual:nil]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSUnitConverter *a = (id)[[NSUnitConverter alloc] init]; printf("%.6g\n", (double)[a baseUnitValueFromValue:0]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSUnitConverterLinear *a = (id)[[NSUnitConverterLinear alloc] init]; printf("%.6g\n", (double)[a baseUnitValueFromValue:0]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSMeasurement *a = (id)[[NSMeasurement alloc] initWithDoubleValue:1 unit:NSUnitLength.meters]; printf("%lld\n", (long long)[a isEqual:nil]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSExpression *a = (id)[NSExpression expressionForKeyPath:@"a"]; id r = [a expressionValueWithObject:nil context:nil]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSExpression *a = (id)[NSExpression expressionForKeyPath:@"a"]; id r = [a copyWithZone:NULL]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSExpression expressionWithFormat:nil argumentArray:nil]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSPointerArray *a = (id)[NSPointerArray strongObjectsPointerArray]; printf("%lld\n", (long long)[a isEqual:nil]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSDateInterval *a = (id)[[NSDateInterval alloc] init]; printf("%lld\n", (long long)[a isEqual:nil]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSUndoManager *a = (id)[[NSUndoManager alloc] init]; id r = [a redoMenuTitleForUndoActionName:nil]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSURLRequest *a = (id)[[NSURLRequest alloc] init]; printf("%lld\n", (long long)[a isEqual:nil]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSCompoundPredicate andPredicateWithSubpredicates:nil]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSMutableCharacterSet *a = (id)[NSMutableCharacterSet characterSetWithCharactersInString:@"a"]; [a removeCharactersInString:nil]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSObject *a = (id)[[NSObject alloc] init]; printf("%lld\n", (long long)[a isKindOfClass:Nil]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSObject *a = (id)[[NSObject alloc] init]; printf("%lld\n", (long long)[a respondsToSelector:NULL]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSObject *a = (id)[[NSObject alloc] init]; printf("%lld\n", (long long)[a isEqual:nil]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSObject *a = (id)[[NSObject alloc] init]; [a doesNotRecognizeSelector:NULL]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSObject *a = (id)[[NSObject alloc] init]; [a setValue:nil forUndefinedKey:nil]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSObject *a = (id)[[NSObject alloc] init]; [a setNilValueForKey:nil]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSObject *a = (id)[[NSObject alloc] init]; printf("%lld\n", (long long)[a isNotEqualTo:nil]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSObject *a = (id)[[NSObject alloc] init]; printf("%lld\n", (long long)[a isLessThanOrEqualTo:nil]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSObject *a = (id)[[NSObject alloc] init]; printf("%lld\n", (long long)[a isGreaterThanOrEqualTo:nil]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSObject *a = (id)[[NSObject alloc] init]; printf("%lld\n", (long long)[a isLike:nil]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { printf("%lld\n", (long long)[NSObject isKindOfClass:Nil]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { printf("%lld\n", (long long)[NSObject isEqual:nil]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { printf("%lld\n", (long long)[NSObject instancesRespondToSelector:NULL]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { printf("%lld\n", (long long)[NSObject isSubclassOfClass:Nil]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { printf("%lld\n", (long long)[NSObject resolveInstanceMethod:NULL]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { [NSObject cancelPreviousPerformRequestsWithTarget:nil]; puts("void"); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSString *a = (id)@"abc"; printf("%lld\n", (long long)[a characterAtIndex:0]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSString *a = (id)@"abc"; printf("%lld\n", (long long)[a isEqual:nil]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSString *a = (id)@"abc"; id r = [a stringByAppendingFormat:nil]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSString *a = (id)[NSString alloc]; id r = [a initWithString:nil]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSString *a = (id)@"abc"; id r = [a substringFromIndex:0]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSString *a = (id)@"abc"; printf("%lld\n", (long long)[a hasPrefix:nil]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSString *a = (id)@"abc"; printf("%lld\n", (long long)[a containsString:nil]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSString *a = (id)@"abc"; id r = [a stringByReplacingOccurrencesOfString:nil withString:nil]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSString *a = (id)@"abc"; printf("%lld\n", (long long)[a compare:nil]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSString *a = (id)@"abc"; P(NSStringFromRange([a rangeOfString:nil options:0])); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSString *a = (id)@"abc"; id r = [a stringByReplacingOccurrencesOfString:nil withString:nil options:0 range:NSMakeRange(0, 0)]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSString *a = (id)@"abc"; printf("%lld\n", (long long)[a localizedCompare:nil]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSString *a = (id)@"abc"; id r = [a stringByFoldingWithOptions:0 locale:nil]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSString *a = (id)@"abc"; id r = [a uppercaseStringWithLocale:nil]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSString *a = (id)@"abc"; id r = [a capitalizedStringWithLocale:nil]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSString *a = (id)@"abc"; id r = [a mutableCopyWithZone:NULL]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSString *a = (id)[NSString alloc]; id r = [a initWithContentsOfFile:nil usedEncoding:NULL error:NULL]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSString *a = (id)[NSString alloc]; id r = [a initWithFormat:nil locale:nil arguments:0]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSString *a = (id)@"abc"; printf("%lld\n", (long long)[a compare:nil options:0 range:NSMakeRange(0, 0)]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSString *a = (id)@"abc"; printf("%lld\n", (long long)[a getCString:NULL maxLength:0 encoding:0]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSString *a = (id)@"abc"; printf("%lld\n", (long long)[a getFileSystemRepresentation:NULL maxLength:0]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSString *a = (id)@"abc"; [a getLineStart:NULL end:NULL contentsEnd:NULL forRange:NSMakeRange(0, 0)]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSString stringWithFormat:nil]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSString stringWithUTF8String:0]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSString stringWithContentsOfFile:nil encoding:0 error:NULL]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSString stringWithContentsOfFile:nil]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSString stringWithContentsOfURL:nil usedEncoding:NULL error:NULL]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSMutableString *a = (id)[NSMutableString stringWithString:@"abc"]; [a deleteCharactersInRange:NSMakeRange(0, 0)]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSNumber *a = (id)@5; printf("%lld\n", (long long)[a isEqual:nil]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSNumber *a = (id)[NSNumber alloc]; id r = [a initWithInt:0]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSNumber *a = (id)[NSNumber alloc]; id r = [a initWithInteger:0]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSNumber *a = (id)[NSNumber alloc]; id r = [a initWithLong:0]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSNumber *a = (id)[NSNumber alloc]; id r = [a initWithChar:0]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
} return 0; }
