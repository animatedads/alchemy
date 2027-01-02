#import <Foundation/Foundation.h>
#include "lib/util.h"
typedef int (^Fn)(int);
static int twice(int x) { return x * 2; }
static int table[] = {1, 2, 3}, other = 5;
static int (*fp)(int) = twice;
int shared = 7;
int from_b(int);
struct pt mid(struct pt a, struct pt b) { return (struct pt){(a.x + b.x) / 2, (a.y + b.y) / 2}; }
@interface Box : NSObject { int table; } - (int)twice; - (int)get:(int)other; @end
@implementation Box
static int made;
- (id)init { if ((self = [super init])) { table = 40; made++; } return self; }
- (int)twice { return twice(table) + made; }
- (int)get:(int)other { Fn f = ^(int other) { return other + table; }; { int table = 1; other += table; } return f(other); }
@end
int main() { @autoreleasepool {
  Box *b = [Box new];
  NSLog(@"%d %d %d", [b twice], [b get:1], fp(table[2]) + other);
  NSLog(@"%d %d", from_b(3), shared);
  struct pt p = mid((struct pt){0, 0}, (struct pt){4, 6}); NSLog(@"%d %d %d", p.x, p.y, area(p));
  NSLog(@"%s %d", greeting, (int)sizeof table);
} return 0; }
