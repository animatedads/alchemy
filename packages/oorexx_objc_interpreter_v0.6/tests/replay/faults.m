#import <Foundation/Foundation.h>
@interface Shop : NSObject
@property (copy) NSString *name;
- (BOOL)open:(int)n error:(NSError **)error;
- (NSString *)load:(NSString *)key error:(NSError **)error;
@end
@implementation Shop
- (BOOL)open:(int)n error:(NSError **)error { return n > 0; }
- (NSString *)load:(NSString *)key error:(NSError **)error { return [key uppercaseString]; }
@end
static int twice(int n) { return n * 2; }
int main() { @autoreleasepool {
  NSDictionary *d = @{@"a": @1, @"b": @2};
  int sum = 0;
  for (NSString *k in @[@"a", @"b"]) { NSNumber *v = [d objectForKey:k]; sum += [v intValue]; }
  Shop *s = [[Shop alloc] init]; NSError *e = nil;
  if (![s open:3 error:&e]) printf("not open: %s\n", [e.domain UTF8String]);
  NSString *t = [s load:@"x" error:&e];
  NSMutableArray *all = [NSMutableArray array];
  @try { [all addObject:t]; } @catch (NSException *x) { printf("caught %s\n", [x.name UTF8String]); }
  sum += twice(1) + twice(2);
  printf("%d %d %d %s\n", sum, (int)all.count, s == nil, e ? [e.domain UTF8String] : "none");
} return 0; }
