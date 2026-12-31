#import <Foundation/Foundation.h>
@interface P : NSObject @property (copy) NSString *n; @property int a; @property (strong) NSArray *kids; @end
@implementation P + (P *)n:(NSString *)n a:(int)a k:(NSArray *)k { P *p = [P new]; p.n = n; p.a = a; p.kids = k; return p; } @end
int main(void) { @autoreleasepool {
 P *x = [P n:@"Ann" a:40 k:@[[P n:@"Bo" a:12 k:@[]], [P n:@"Cy" a:7 k:@[]]]], *y = [P n:@"Dee" a:31 k:@[]]; NSArray *l = @[x, y];
  for (NSString *f in @[@"a + 2 * 3 == 46", @"(a - 1) / 3 == 10", @"kids.@count == 0 AND (a > 5 OR n == 'x')", @"ANY kids.a > 10", @"ALL kids.a > 10", @"NONE kids.a > 10", @"SUBQUERY(kids, $k, $k.a > 10).@count > 0", @"n.length + 1 = 4", @"max:({3, a}) = 31"]) {
  @try { NSPredicate *p = [NSPredicate predicateWithFormat:f]; printf("%s:", f.UTF8String); for (P *q in [l filteredArrayUsingPredicate:p]) printf(" %s", q.n.UTF8String); printf(" %d %d\n", [p isKindOfClass:[NSComparisonPredicate class]], [p isKindOfClass:[NSCompoundPredicate class]]); } @catch (NSException *e) { printf(" %s\n", e.name.UTF8String); } }
 for (NSString *f in @[@"1 + 2 * 3", @"7 / 2", @"7.0 / 2", @"2 ** 10", @"(1 + 2) * 3", @"sqrt:(16)", @"average:({1, 2, 4})", @"max:({3, 9, 2})", @"-3 + 5"]) { NSExpression *e = [NSExpression expressionWithFormat:f]; printf("%s = %s\n", f.UTF8String, [[e expressionValueWithObject:nil context:nil] description].UTF8String); }
 NSCompoundPredicate *c = (id)[NSPredicate predicateWithFormat:@"a > 1 AND n == 'q' AND a < 9"]; printf("%lu %lu\n", (unsigned long)c.subpredicates.count, (unsigned long)c.compoundPredicateType);
} return 0; }
