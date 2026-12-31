#import <Foundation/Foundation.h>
@interface Shout : NSFormatter
@end
@implementation Shout
- (NSString *)stringForObjectValue:(id)v { return [[v description] stringByAppendingString:@"!"]; }
- (BOOL)getObjectValue:(id *)o forString:(NSString *)s errorDescription:(NSString **)e { if (![s hasSuffix:@"!"]) { if (e) *e = @"no shout"; return NO; } if (o) *o = [s substringToIndex:s.length - 1]; return YES; }
@end
int main(void) { @autoreleasepool {
  NSFormatter *f = [[Shout alloc] init]; id v = nil; NSString *e = nil;
  printf("%s %s\n", [f stringForObjectValue:@12].UTF8String, [f editingStringForObjectValue:@"x"].UTF8String);
  BOOL a = [f getObjectValue:&v forString:@"hey!" errorDescription:&e]; printf("%d %s\n", a, [v UTF8String]);
  a = [f getObjectValue:&v forString:@"hey" errorDescription:&e]; printf("%d %s\n", a, e.UTF8String);
  printf("%d %d %d\n", [[NSNumberFormatter new] isKindOfClass:[NSFormatter class]], [[NSDateFormatter new] isKindOfClass:[NSFormatter class]], [f isKindOfClass:[NSNumberFormatter class]]);
} return 0; }
