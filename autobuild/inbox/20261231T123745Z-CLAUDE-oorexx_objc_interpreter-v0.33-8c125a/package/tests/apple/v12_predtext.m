#import <Foundation/Foundation.h>
@interface P : NSObject @property (copy) NSString *name; @property int age; @property (copy) NSArray *tags; @end @implementation P @end
P *p(NSString *n, int a, NSArray *t) { P *x = [P new]; x.name = n; x.age = a; x.tags = t; return x; }
int main(void) { @autoreleasepool {
 NSArray *all = @[p(@"Zoë", 30, @[@"a", @"b"]), p(@"bob", 17, @[]), p(@"Ann", 44, @[@"b"])];
 NSPredicate *v = [NSPredicate predicateWithFormat:@"age > $MIN AND name BEGINSWITH[c] $PRE"];
 NSPredicate *w = [v predicateWithSubstitutionVariables:@{@"MIN": @20, @"PRE": @"z"}]; printf("%lu\n", [all filteredArrayUsingPredicate:w].count);
 printf("%d %d\n", [v evaluateWithObject:all[2] substitutionVariables:@{@"MIN": @20, @"PRE": @"a"}], [v evaluateWithObject:all[2] substitutionVariables:@{@"MIN": @50, @"PRE": @"a"}]);
 @try { [v evaluateWithObject:all[0]]; } @catch (NSException *e) { printf("%s\n", e.name.UTF8String); }
 printf("%lu %lu\n", [all filteredArrayUsingPredicate:[NSPredicate predicateWithValue:YES]].count, [all filteredArrayUsingPredicate:[NSPredicate predicateWithValue:NO]].count);
 printf("%lu %lu\n", [all filteredArrayUsingPredicate:[NSPredicate predicateWithFormat:@"name ==[cd] %@", @"ZOE"]].count, [all filteredArrayUsingPredicate:[NSPredicate predicateWithFormat:@"name ==[c] %@", @"ZOE"]].count);
 NSPredicate *a = [NSPredicate predicateWithFormat:@"age >= 18"], *b = [NSPredicate predicateWithFormat:@"%K CONTAINS %@" argumentArray:@[@"name", @"n"]];
 NSCompoundPredicate *c = [NSCompoundPredicate andPredicateWithSubpredicates:@[a, b]], *d = [NSCompoundPredicate orPredicateWithSubpredicates:@[a, b]], *n = [NSCompoundPredicate notPredicateWithSubpredicate:a];
 printf("%lu %lu %lu %lu %lu\n", [all filteredArrayUsingPredicate:c].count, [all filteredArrayUsingPredicate:d].count, [all filteredArrayUsingPredicate:n].count, (unsigned long)c.compoundPredicateType, c.subpredicates.count);
 printf("%lu %lu\n", [all filteredArrayUsingPredicate:[NSCompoundPredicate andPredicateWithSubpredicates:@[]]].count, [all filteredArrayUsingPredicate:[NSCompoundPredicate orPredicateWithSubpredicates:@[]]].count);
#if 1
 for (NSString *f in @[@"age = 5 && name == 'x'", @"(a == 1 or b == 2) and c <> 3", @"not a == 1", @"ANY tags == 'b'", @"name IN {'a', 'b'}", @"SELF MATCHES[c] 'x.*'", @"x BETWEEN {1, 5}", @"flag == YES", @"n == nil", @"a == 1 AND b == 2 AND c == 3", @"NOT (a == 1 AND b == 2)"]) NSLog(@"%@", [NSPredicate predicateWithFormat:f].predicateFormat);
 NSLog(@"%@ | %@ | %@", c, d, n);
#endif
} return 0; }
