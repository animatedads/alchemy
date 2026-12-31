#import <Foundation/Foundation.h>
int main(void) { @autoreleasepool {
 NSTextCheckingResult *m;
 @autoreleasepool { NSRegularExpression *x = [NSRegularExpression regularExpressionWithPattern:@"(?<year>\\d{4})-(?<month>\\d\\d)" options:0 error:NULL]; m = [x firstMatchInString:@"on 2026-12-26" options:0 range:NSMakeRange(0, 13)]; }
 printf("%lu %lu %s\n", [m rangeWithName:@"year"].location, [m rangeWithName:@"month"].location, m.regularExpression.pattern.UTF8String);
} return 0; }
