#import <Foundation/Foundation.h>
@protocol Visitor;
@protocol Node <NSObject>
- (id)accept:(id<Visitor>)v;
@end
@interface Num : NSObject <Node> @property (nonatomic, assign) double value; + (instancetype)of:(double)v; @end
@interface Bin : NSObject <Node>
@property (nonatomic, strong) id<Node> left, right;
@property (nonatomic, assign) char op;
- (instancetype)initWithOp:(char)op left:(id<Node>)l right:(id<Node>)r NS_DESIGNATED_INITIALIZER;
@end
@protocol Visitor <NSObject>
- (id)num:(Num *)n;
- (id)bin:(Bin *)b;
@end
@implementation Num
+ (instancetype)of:(double)v { Num *n = [self new]; n.value = v; return n; }
- (id)accept:(id<Visitor>)v { return [v num:self]; }
@end
@implementation Bin
- (instancetype)initWithOp:(char)op left:(id<Node>)l right:(id<Node>)r { if ((self = [super init])) { _op = op; _left = l; _right = r; } return self; }
- (id)accept:(id<Visitor>)v { return [v bin:self]; }
@end
@interface Eval : NSObject <Visitor> @end
@implementation Eval
- (id)num:(Num *)n { return @(n.value); }
- (id)bin:(Bin *)b {
  double l = [[b.left accept:self] doubleValue], r = [[b.right accept:self] doubleValue];
  switch (b.op) { case '+': return @(l + r); case '-': return @(l - r); case '*': return @(l * r);
    case '/': { if (r == 0) @throw [NSException exceptionWithName:@"DivideByZero" reason:[NSString stringWithFormat:@"%g / %g", l, r] userInfo:nil]; return @(l / r); }
    default: return nil; }
}
@end
@interface Show : NSObject <Visitor> @end
@implementation Show
- (id)num:(Num *)n { return [NSString stringWithFormat:@"%g", n.value]; }
- (id)bin:(Bin *)b { return [NSString stringWithFormat:@"(%@ %c %@)", [b.left accept:self], b.op, [b.right accept:self]]; }
@end
@interface Queue : NSObject { NSMutableArray *_a; }
- (void)enqueue:(id)x; - (id)dequeue; @property (nonatomic, readonly, getter=isEmpty) BOOL empty;
@end
@implementation Queue
- (id)init { self = [super init]; if (self) _a = [[NSMutableArray alloc] init]; return self; }
- (void)enqueue:(id)x { [_a addObject:x]; }
- (id)dequeue { if (!_a.count) return nil; id x = _a[0]; [_a removeObjectAtIndex:0]; return x; }
- (BOOL)isEmpty { return _a.count == 0; }
@end
NSDictionary *graph(void) { return @{@"A": @[@"B", @"C"], @"B": @[@"D"], @"C": @[@"D", @"E"], @"D": @[@"F"], @"E": @[@"F"], @"F": @[]}; }
NSArray *bfs(NSDictionary *g, NSString *from) {
  Queue *q = [Queue new]; NSMutableSet *seen = [NSMutableSet setWithObject:from]; NSMutableArray *out = [NSMutableArray new]; [q enqueue:from];
  while (!q.isEmpty) { NSString *n = [q dequeue]; [out addObject:n]; for (NSString *m in g[n]) if (![seen containsObject:m]) { [seen addObject:m]; [q enqueue:m]; } }
  return out;
}
void sieve(int n) { BOOL c[50] = {NO}; for (int i = 2; i < n; i++) { if (c[i]) continue; printf("%d ", i); for (int j = i * i; j < n; j += i) c[j] = YES; } printf("\n"); }
void swap(int *a, int *b) { int t = *a; *a = *b; *b = t; }
int main(void) {
  @autoreleasepool {
    id<Node> e = [[Bin alloc] initWithOp:'*' left:[[Bin alloc] initWithOp:'+' left:[Num of:1] right:[Num of:2.5]] right:[Num of:4]];
    NSLog(@"%@ = %@", [e accept:[Show new]], [e accept:[Eval new]]);
    @try { [[[Bin alloc] initWithOp:'/' left:e right:[Num of:0]] accept:[Eval new]]; } @catch (NSException *x) { NSLog(@"%@: %@", x.name, x.reason); }
    NSLog(@"%@", [bfs(graph(), @"A") componentsJoinedByString:@">"]);
    sieve(50); int a = 1, b = 2; swap(&a, &b); printf("%d %d\n", a, b);
    int arr[] = {5, 2, 9, 1}; int n = sizeof(arr) / sizeof(arr[0]);
    for (int i = 0; i < n - 1; i++) for (int j = 0; j < n - 1 - i; j++) if (arr[j] > arr[j + 1]) swap(&arr[j], &arr[j + 1]);
    for (int i = 0; i < n; i++) printf("%d ", arr[i]); printf("\n");
  }
  return 0;
}
