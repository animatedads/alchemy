#import <Foundation/Foundation.h>
int main(void) { @autoreleasepool { NSNumber *a = @1, *b = @1, *c = [NSNumber numberWithInt:1], *d = @1.5, *e = @1.5, *f = @YES, *g = @YES, *h = @(1LL << 60), *i = @(1LL << 60), *j = @0.1, *k = @0.1; int x = 5;
 printf("%d%d%d%d%d%d\n", a == b, a == c, d == e, f == g, h == i, j == k); printf("%d\n", @(x) == @5);
 NSArray *l = @[@1, @2]; printf("%lu %d\n", (unsigned long)[l indexOfObjectIdenticalTo:@2], [@"a" isEqualToString:(id)@1]); NSString *s = @"ab", *t = [NSString stringWithFormat:@"ab"]; printf("%d\n", s == t); } return 0; }
