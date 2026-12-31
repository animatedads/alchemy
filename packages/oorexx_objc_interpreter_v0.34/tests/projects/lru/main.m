#import "LRU.h"
int main() { @autoreleasepool {
  LRU<NSString *, NSNumber *> *c = [[LRU alloc] initWithCapacity:3]; NSMutableArray *gone = [NSMutableArray new];
  c.evicted = ^(NSString *k, NSNumber *v) { [gone addObject:k]; };
  int i = 0; for (NSString *k in @[@"a", @"b", @"c", @"a", @"d", @"e", @"b"]) { if (!c[k]) c[k] = @(++i); }
  NSLog(@"%@ %lu %@", c, (unsigned long)c.count, [gone componentsJoinedByString:@""]);
  c[@"e"] = nil; c[@"b"] = @99; NSLog(@"%@ %@", c, c[@"zz"]);
  @try { (void)[[LRU alloc] initWithCapacity:0]; } @catch (NSException *e) { NSLog(@"%@", e.name); }
} return 0; }
