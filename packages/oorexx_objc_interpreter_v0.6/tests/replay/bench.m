#import <Foundation/Foundation.h>
#import <dispatch/dispatch.h>
@interface Account : NSObject
@property (copy) NSString *owner; @property int balance; @property (copy) void (^onChange)(int);
@end
@implementation Account
- (void)put:(int)n { int before = self.balance; self.balance = before + n; if (self.onChange) self.onChange(self.balance - before); }
@end
static int total(NSArray *all) { int sum = 0; for (Account *a in all) { sum += a.balance; } return sum; }
int main() { @autoreleasepool {
  NSMutableArray *all = [NSMutableArray array]; __block int changes = 0;
  for (int i = 1; i <= 3; i++) {
    Account *a = [Account new]; a.owner = [NSString stringWithFormat:@"n%d", i];
    a.onChange = ^(int by) { changes += by; };
    [a put:i * 10]; [all addObject:a];
  }
  double rate = 0.5; NSString *label = @"sum"; const char *c = "cents";
  dispatch_group_t g = dispatch_group_create(); __block int late = 0;
  dispatch_group_async(g, dispatch_get_global_queue(0, 0), ^{ int here = 5; late = here; });
  dispatch_group_wait(g, DISPATCH_TIME_FOREVER);
  @try { [all objectAtIndex:9]; } @catch (NSException *e) { changes = -changes; }
  printf("%s %d %.1f %d %d %s\n", [label UTF8String], total(all), rate * total(all), changes, late, c);
} return 0; }
