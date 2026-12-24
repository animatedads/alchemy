#import <Foundation/Foundation.h>
@class Account;
@protocol AccountDelegate <NSObject>
- (void)account:(Account *)a changedTo:(double)balance;
@optional
- (BOOL)account:(Account *)a mayTake:(double)amount;
@end
@interface Account : NSObject
@property (nonatomic, weak) id<AccountDelegate> delegate;
@property (nonatomic, readonly) double balance;
@property (nonatomic, strong) NSMutableArray<NSNumber *> *history;
- (BOOL)take:(double)x error:(NSError **)e;
- (void)put:(double)x;
@end
@interface Account ()
@property (nonatomic, readwrite) double balance;
@end
@implementation Account
- (instancetype)init { if (self = [super init]) { _history = [NSMutableArray new]; } return self; }
- (void)put:(double)x { self.balance += x; [self.history addObject:@(x)]; [self.delegate account:self changedTo:self.balance]; }
- (BOOL)take:(double)x error:(NSError **)e {
  if ([self.delegate respondsToSelector:@selector(account:mayTake:)] && ![self.delegate account:self mayTake:x]) return NO;
  if (x > _balance) { if (e) *e = [NSError errorWithDomain:@"Bank" code:1 userInfo:nil]; return NO; }
  self.balance -= x; [_history addObject:@(-x)]; [_delegate account:self changedTo:_balance]; return YES;
}
@end
@interface Clerk : NSObject <AccountDelegate>
@property int calls;
@end
@implementation Clerk
- (void)account:(Account *)a changedTo:(double)b { self.calls++; printf("now %.2f\n", b); }
- (BOOL)account:(Account *)a mayTake:(double)amount { return amount < 1000; }
@end
@interface Stack<T> : NSObject
- (void)push:(T)x; - (T)pop; @property (readonly) NSUInteger size;
@end
@implementation Stack { NSMutableArray *_items; }
- (instancetype)init { self = [super init]; _items = [NSMutableArray array]; return self; }
- (void)push:(id)x { [_items addObject:x]; }
- (id)pop { id x = [_items lastObject]; [_items removeLastObject]; return x; }
- (NSUInteger)size { return _items.count; }
@end
static NSString *const kName = @"const";
static const int kMax = 3;
int gcd(int a, int b) { return b == 0 ? a : gcd(b, a % b); }
int main(int argc, const char *argv[]) {
  @autoreleasepool {
    Account *a = [Account new]; Clerk *c = [Clerk new]; a.delegate = c;
    [a put:100.5]; NSError *err = nil;
    printf("%d\n", [a take:50 error:&err]); printf("%d %s %ld\n", [a take:500 error:&err], [err.domain UTF8String], (long)err.code);
    printf("%d %d\n", [a take:5000 error:NULL], c.calls);
    double sum = 0; for (NSNumber *n in a.history) sum += n.doubleValue; printf("%.1f %lu\n", sum, (unsigned long)a.history.count);
    Stack<NSString *> *s = [Stack new]; [s push:@"x"]; [s push:kName]; NSString *top = [s pop]; printf("%s %lu %s\n", [top UTF8String], (unsigned long)s.size, [[s pop] UTF8String]);
    c = nil; [a put:1]; printf("%d\n", a.delegate == nil);
    NSMutableDictionary<NSString *, NSMutableArray *> *groups = [NSMutableDictionary dictionary];
    for (NSString *w in @[@"apple", @"bob", @"avocado", @"cat", @"bean"]) { NSString *k = [w substringToIndex:1]; if (!groups[k]) groups[k] = [NSMutableArray array]; [groups[k] addObject:w]; }
    for (NSString *k in [[groups allKeys] sortedArrayUsingSelector:@selector(compare:)]) printf("%s: %s\n", [k UTF8String], [[groups[k] componentsJoinedByString:@" "] UTF8String]);
    for (int i = 0; i < kMax; ++i) { for (int j = 0; j < kMax; j++) { if (j == i) continue; printf("%d%d ", i, j); } } printf("%d\n", gcd(48, 36));
    NSMutableString *out = [@"" mutableCopy]; for (int i = 1; i <= 15; i++) { [out appendString:(i % 15 == 0 ? @"FizzBuzz" : i % 5 == 0 ? @"Buzz" : i % 3 == 0 ? @"Fizz" : [NSString stringWithFormat:@"%d", i])]; if (i < 15) [out appendString:@" "]; } puts(out.UTF8String);
    unichar ch = [@"Zed" characterAtIndex:0]; printf("%c %d\n", ch, ch);
    int grid[2][3] = {{1, 2, 3}, {4, 5, 6}}; printf("%d %d\n", grid[1][0], grid[0][2]);
  }
  return 0;
}
