#import <Foundation/Foundation.h>
#include <objc/runtime.h>
/* calls with arguments of the wrong kind, or none: what a program compiled with clang and gnustep-base prints */
static void P(id r) { printf("%s\n", r ? [[r description] UTF8String] : "nil"); }
int main(void) { @autoreleasepool {
  @try { NSByteCountFormatter *a = (id)[[NSByteCountFormatter alloc] init]; id r = [a stringFromByteCount:99]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSByteCountFormatter stringFromByteCount:99 countStyle:99]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSCompoundPredicate *a = (id)[NSCompoundPredicate alloc]; id r = [a initWithType:99 subpredicates:nil]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { [NSObject setVersion:99]; puts("void"); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSString *a = (id)@"abc"; id r = [a substringToIndex:99]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSString *a = (id)[NSString alloc]; id r = [a initWithContentsOfFile:nil encoding:99 error:NULL]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSString *a = (id)@"abc"; P(NSStringFromRange([a rangeOfString:nil options:99 range:NSMakeRange(99, 5)])); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSString *a = (id)@"abc"; id r = [a stringByReplacingCharactersInRange:NSMakeRange(99, 5) withString:nil]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSString *a = (id)@"abc"; printf("%lld\n", (long long)[a maximumLengthOfBytesUsingEncoding:99]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSString *a = (id)@"abc"; printf("%lld\n", (long long)[a compare:nil options:99]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSString *a = (id)@"abc"; P(NSStringFromRange([a rangeOfComposedCharacterSequenceAtIndex:99])); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSString *a = (id)@"abc"; [a getCharacters:NULL range:NSMakeRange(99, 5)]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSString *a = (id)[NSString alloc]; id r = [a initWithContentsOfURL:nil encoding:99 error:NULL]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSString *a = (id)@"abc"; P(NSStringFromRange([a rangeOfString:nil options:99 range:NSMakeRange(99, 5) locale:nil])); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSString *a = (id)@"abc"; printf("%lld\n", (long long)[a compare:nil options:99 range:NSMakeRange(99, 5) locale:nil]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSString *a = (id)@"abc"; P(NSStringFromRange([a paragraphRangeForRange:NSMakeRange(99, 5)])); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSString *a = (id)@"abc"; [a getParagraphStart:NULL end:NULL contentsEnd:NULL forRange:NSMakeRange(99, 5)]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSString stringWithContentsOfURL:nil encoding:99 error:NULL]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSMutableString *a = (id)[NSMutableString stringWithString:@"abc"]; printf("%lld\n", (long long)[a replaceOccurrencesOfString:nil withString:nil options:99 range:NSMakeRange(99, 5)]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSNumber *a = (id)[NSNumber alloc]; id r = [a initWithUnsignedInteger:99]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSNumber *a = (id)[NSNumber alloc]; id r = [a initWithLongLong:99]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSNumber numberWithInteger:99]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSNumber numberWithUnsignedInteger:99]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSNumber numberWithLongLong:99]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSNumber numberWithUnsignedLongLong:99]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSArray *a = (id)@[@1,@2]; id r = [a objectAtIndex:99]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSArray *a = (id)@[@1,@2]; printf("%lld\n", (long long)[a indexOfObject:nil inRange:NSMakeRange(99, 5)]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSArray *a = (id)@[@1,@2]; [a getObjects:NULL range:NSMakeRange(99, 5)]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSArray *a = (id)@[@1,@2]; printf("%lld\n", (long long)[a indexOfObjectIdenticalTo:nil inRange:NSMakeRange(99, 5)]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSMutableArray *a = (id)[NSMutableArray arrayWithObjects:@1,@2,nil]; [a insertObject:nil atIndex:99]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSMutableArray *a = (id)[NSMutableArray arrayWithObjects:@1,@2,nil]; [a exchangeObjectAtIndex:99 withObjectAtIndex:99]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSMutableArray *a = (id)[NSMutableArray arrayWithObjects:@1,@2,nil]; [a replaceObjectsInRange:NSMakeRange(99, 5) withObjectsFromArray:nil range:NSMakeRange(99, 5)]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSCharacterSet *a = (id)[NSCharacterSet decimalDigitCharacterSet]; printf("%lld\n", (long long)[a longCharacterIsMember:99]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSData *a = (id)[@"abc" dataUsingEncoding:4]; id r = [a subdataWithRange:NSMakeRange(99, 5)]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSData *a = (id)[NSData alloc]; id r = [a initWithBase64EncodedData:nil options:99]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSData *a = (id)[NSData alloc]; id r = [a initWithContentsOfFile:nil options:99 error:NULL]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSIndexSet *a = (id)[NSIndexSet indexSetWithIndex:3]; printf("%lld\n", (long long)[a countOfIndexesInRange:NSMakeRange(99, 5)]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSIndexSet *a = (id)[NSIndexSet indexSetWithIndex:3]; printf("%lld\n", (long long)[a indexInRange:NSMakeRange(99, 5) options:99 passingTest:nil]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSOrderedSet *a = (id)[NSOrderedSet orderedSetWithObject:@1]; id r = [a objectAtIndexedSubscript:99]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSMutableOrderedSet *a = (id)[NSMutableOrderedSet orderedSetWithObject:@1]; [a removeObjectAtIndex:99]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { [NSNumberFormatter setDefaultFormatterBehavior:99]; puts("void"); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSDecimalNumber *a = (id)[NSDecimalNumber alloc]; id r = [a initWithInteger:99]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSDecimalNumber *a = (id)[NSDecimalNumber alloc]; id r = [a initWithLongLong:99]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSDecimalNumber *a = (id)[NSDecimalNumber alloc]; id r = [a initWithUnsignedInt:99]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSDecimalNumber numberWithInteger:99]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSDecimalNumber numberWithLongLong:99]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSDecimalNumber numberWithUnsignedInt:99]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSDecimalNumber decimalNumberWithMantissa:99 exponent:99 isNegative:0]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSRegularExpression *a = (id)[NSRegularExpression alloc]; id r = [a initWithPattern:nil options:99 error:NULL]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSRegularExpression regularExpressionWithPattern:nil options:99 error:NULL]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSInvocation *a = (id)[NSInvocation invocationWithMethodSignature:[@"" methodSignatureForSelector:@selector(length)]]; [a getArgument:NULL atIndex:99]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSPropertyListSerialization propertyListFromData:nil mutabilityOption:99 format:NULL errorDescription:NULL]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSAttributedString *a = (id)[[NSAttributedString alloc] initWithString:@"abc"]; id r = [a attributesAtIndex:99 effectiveRange:NULL]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSAttributedString *a = (id)[[NSAttributedString alloc] initWithString:@"abc"]; id r = [a attributedSubstringFromRange:NSMakeRange(99, 5)]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSAttributedString *a = (id)[[NSAttributedString alloc] initWithString:@"abc"]; id r = [a attribute:nil atIndex:99 longestEffectiveRange:NULL inRange:NSMakeRange(99, 5)]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSMutableAttributedString *a = (id)[[NSMutableAttributedString alloc] initWithString:@"abc"]; [a removeAttribute:nil range:NSMakeRange(99, 5)]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSMutableAttributedString *a = (id)[[NSMutableAttributedString alloc] initWithString:@"abc"]; [a deleteCharactersInRange:NSMakeRange(99, 5)]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSIndexPath *a = (id)[NSIndexPath indexPathWithIndex:3]; printf("%lld\n", (long long)[a indexAtPosition:99]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSString *a = (id)@"abc"; id r = [a substringFromIndex:99]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSString *a = (id)@"abc"; id r = [a substringWithRange:NSMakeRange(99, 5)]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSString *a = (id)@"abc"; P(NSStringFromRange([a rangeOfString:nil options:99])); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSString *a = (id)@"abc"; id r = [a stringByReplacingOccurrencesOfString:nil withString:nil options:99 range:NSMakeRange(99, 5)]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSString *a = (id)@"abc"; id r = [a stringByFoldingWithOptions:99 locale:nil]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSString *a = (id)@"abc"; P(NSStringFromRange([a rangeOfCharacterFromSet:nil options:99 range:NSMakeRange(99, 5)])); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSString *a = (id)@"abc"; printf("%lld\n", (long long)[a compare:nil options:99 range:NSMakeRange(99, 5)]); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSString *a = (id)@"abc"; P(NSStringFromRange([a lineRangeForRange:NSMakeRange(99, 5)])); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSString *a = (id)@"abc"; [a getLineStart:NULL end:NULL contentsEnd:NULL forRange:NSMakeRange(99, 5)]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSString *a = (id)@"abc"; P(NSStringFromRange([a rangeOfComposedCharacterSequencesForRange:NSMakeRange(99, 5)])); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSString stringWithContentsOfFile:nil encoding:99 error:NULL]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSMutableString *a = (id)[NSMutableString stringWithString:@"abc"]; [a deleteCharactersInRange:NSMakeRange(99, 5)]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSMutableString *a = (id)[NSMutableString stringWithString:@"abc"]; [a replaceCharactersInRange:NSMakeRange(99, 5) withString:nil]; P(a); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSNumber *a = (id)[NSNumber alloc]; id r = [a initWithInt:99]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSNumber *a = (id)[NSNumber alloc]; id r = [a initWithInteger:99]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSNumber *a = (id)[NSNumber alloc]; id r = [a initWithLong:99]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSNumber *a = (id)[NSNumber alloc]; id r = [a initWithUnsignedInt:99]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSNumber *a = (id)[NSNumber alloc]; id r = [a initWithUnsignedLong:99]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { NSNumber *a = (id)[NSNumber alloc]; id r = [a initWithUnsignedLongLong:99]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSNumber numberWithInt:99]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSNumber numberWithLong:99]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
  @try { id r = [NSNumber numberWithUnsignedInt:99]; P(r); } @catch (NSException *e) { printf("THROW %s\n", e.name.UTF8String); }
} return 0; }
