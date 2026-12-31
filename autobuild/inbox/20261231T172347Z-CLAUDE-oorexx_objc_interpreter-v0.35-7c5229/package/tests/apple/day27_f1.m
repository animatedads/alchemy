// -fno-objc-arc  containers: when does each let go
#import <Foundation/Foundation.h>
#include <objc/runtime.h>
#include <dispatch/dispatch.h>
#include <string.h>
#include <stdlib.h>
@interface T : NSObject <NSCopying> { @public NSString *n; id held; } + (T *)t:(NSString *)n; - (NSString *)n; - (id)other; - (void)setOther:(id)o; @end
@implementation T + (T *)t:(NSString *)n { T *x = [[T alloc] init]; x->n = [n copy]; return [x autorelease]; } - (void)dealloc { printf("~%s ", [n UTF8String]); [n release]; [held release]; [super dealloc]; } - (NSString *)n { return n; } - (id)other { return held; } - (void)setOther:(id)o { [o retain]; [held release]; held = o; } - (id)copyWithZone:(NSZone *)z { T *x = [[T alloc] init]; x->n = [[n stringByAppendingString:@"+"] copy]; return x; } - (BOOL)isEqual:(id)o { return [o isKindOfClass:[T class]] && [n isEqual:[o n]]; } - (NSUInteger)hash { return [n length]; } - (NSComparisonResult)compare:(T *)o { return [n compare:[o n]]; } @end
#define P(what, ...) do { printf("%-12s", what); NSAutoreleasePool *p_ = [NSAutoreleasePool new]; __VA_ARGS__; printf("| "); [p_ drain]; printf("\n"); } while (0)
#define N(x) T *x = [[T alloc] init]; x->n = @#x
int main(void) { NSAutoreleasePool *pool = [NSAutoreleasePool new];
P("remove", N(a); N(b); NSMutableArray *m = [NSMutableArray new]; [m addObject:a]; [m addObject:b]; [a release]; [b release]; [m removeObjectAtIndex:0]; printf(". "); [m release]);
P("replace", N(a); N(b); NSMutableArray *m = [NSMutableArray new]; [m addObject:a]; [a release]; [m replaceObjectAtIndex:0 withObject:b]; [b release]; printf(". "); [m removeAllObjects]; printf(". "); [m release]);
P("subscript", N(a); N(b); NSMutableArray *m = [NSMutableArray new]; m[0] = a; [a release]; m[0] = b; [b release]; printf(". "); [m release]);
P("setArray", N(a); N(b); NSMutableArray *m = [[NSMutableArray alloc] initWithObjects:a, nil]; [a release]; NSArray *q = [[NSArray alloc] initWithObjects:b, nil]; [b release]; [m setArray:q]; printf(". "); [q release]; [m removeLastObject]; printf(". "); [m release]);
P("exchange", N(a); N(b); NSMutableArray *m = [[NSMutableArray alloc] initWithObjects:a, b, nil]; [a release]; [b release]; [m exchangeObjectAtIndex:0 withObjectAtIndex:1]; [m removeObjectAtIndex:0]; printf(". "); [m release]);
P("ranges", N(a); N(b); N(c); NSMutableArray *m = [[NSMutableArray alloc] initWithObjects:a, b, c, nil]; [a release]; [b release]; [c release]; [m removeObjectsInRange:NSMakeRange(1, 1)]; printf(". "); [m removeObjectsAtIndexes:[NSIndexSet indexSetWithIndex:1]]; printf(". "); [m replaceObjectsInRange:NSMakeRange(0, 1) withObjectsFromArray:[NSArray array]]; printf(". "); [m release]);
P("dict", N(a); N(b); N(c); NSMutableDictionary *d = [NSMutableDictionary new]; [d setObject:a forKey:@"1"]; [a release]; [d setObject:b forKey:@"1"]; [b release]; printf(". "); d[@"2"] = c; [c release]; [d removeObjectForKey:@"1"]; printf(". "); d[@"2"] = nil; printf(". "); [d release]);
P("keys", N(a); N(b); NSMutableDictionary *d = [NSMutableDictionary new]; [d setObject:b forKey:a]; [a release]; [b release]; printf(". "); [d removeAllObjects]; printf(". "); [d release]);
P("valueForKey", N(a); NSMutableDictionary *d = [NSMutableDictionary new]; [d setValue:a forKey:@"k"]; [a release]; [d setValue:nil forKey:@"k"]; printf(". "); [d release]);
P("set", N(a); N(b); NSMutableSet *s = [NSMutableSet new]; [s addObject:a]; [s addObject:b]; [a release]; [b release]; [s removeObject:a]; printf(". "); [s minusSet:[NSSet setWithSet:s]]; printf(". "); [s release]);
P("counted", N(a); NSCountedSet *s = [NSCountedSet new]; [s addObject:a]; [s addObject:a]; [a release]; [s removeObject:a]; printf(". "); [s removeObject:a]; printf(". "); [s release]);
P("ordered", N(a); N(b); NSMutableOrderedSet *s = [NSMutableOrderedSet new]; [s addObject:a]; [s addObject:b]; [a release]; [b release]; [s removeObjectAtIndex:1]; printf(". "); [s release]);
P("maptable", N(a); N(b); NSMapTable *m = [[NSMapTable strongToStrongObjectsMapTable] retain]; [m setObject:b forKey:a]; [a release]; [b release]; [m removeObjectForKey:a]; printf(". "); [m release]);
P("cache", N(a); NSCache *c = [NSCache new]; [c setObject:a forKey:@"x"]; [a release]; [c removeObjectForKey:@"x"]; printf(". "); [c release]);
P("nested", N(a); NSArray *i = [[NSArray alloc] initWithObjects:a, nil]; [a release]; NSDictionary *o = [[NSDictionary alloc] initWithObjectsAndKeys:i, @"i", nil]; [i release]; printf(". "); [o release]);
P("literals", N(a); NSArray *x = [@[ a, @[ a ] ] retain]; [a release]; printf(". "); [x release]);
P("mutcopy", N(a); NSArray *x = [[NSArray alloc] initWithObjects:a, nil]; [a release]; NSMutableArray *y = [x mutableCopy]; [x release]; printf(". "); [y release]);
P("sorted", N(b); N(a); NSArray *x = [[NSArray alloc] initWithObjects:b, a, nil]; [a release]; [b release]; NSArray *y = [[x sortedArrayUsingSelector:@selector(compare:)] retain]; [x release]; printf(". "); [y release]);
P("filter", N(a); N(bb); NSMutableArray *x = [[NSMutableArray alloc] initWithObjects:a, bb, nil]; [a release]; [bb release]; [x filterUsingPredicate:[NSPredicate predicateWithFormat:@"n.length > 1"]]; printf(". "); [x release]);
P("userInfo", N(a); NSError *e = [[NSError alloc] initWithDomain:@"d" code:1 userInfo:[[[NSDictionary alloc] initWithObjectsAndKeys:a, @"a", nil] autorelease]]; [a release]; [e release]; printf(". "));
[pool drain]; return 0; }
