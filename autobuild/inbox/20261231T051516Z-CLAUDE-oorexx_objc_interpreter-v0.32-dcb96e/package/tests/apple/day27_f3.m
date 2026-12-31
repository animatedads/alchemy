// -fno-objc-arc  enumerating, copying, archiving, sorting: what is left behind
#import <Foundation/Foundation.h>
#include <objc/runtime.h>
#include <dispatch/dispatch.h>
#include <string.h>
#include <stdlib.h>
#include <unistd.h>
@interface T : NSObject <NSCopying> { @public NSString *n; id held; } + (T *)t:(NSString *)n; - (NSString *)n; - (id)other; - (void)setOther:(id)o; @end
@implementation T + (T *)t:(NSString *)n { T *x = [[T alloc] init]; x->n = [n copy]; return [x autorelease]; } - (void)dealloc { printf("~%s ", [n UTF8String]); [n release]; [held release]; [super dealloc]; } - (NSString *)n { return n; } - (id)other { return held; } - (void)setOther:(id)o { [o retain]; [held release]; held = o; } - (id)copyWithZone:(NSZone *)z { T *x = [[T alloc] init]; x->n = [[n stringByAppendingString:@"+"] copy]; return x; } - (BOOL)isEqual:(id)o { return [o isKindOfClass:[T class]] && [n isEqual:[o n]]; } - (NSUInteger)hash { return [n length]; } - (NSComparisonResult)compare:(T *)o { return [n compare:[o n]]; } @end
#define P(what, ...) do { printf("%-12s", what); NSAutoreleasePool *p_ = [NSAutoreleasePool new]; __VA_ARGS__; printf("| "); [p_ drain]; printf("\n"); } while (0)
#define N(x) T *x = [[T alloc] init]; x->n = @#x
@interface C : T <NSCoding> @end @implementation C - (void)encodeWithCoder:(NSCoder *)c { [c encodeObject:n forKey:@"n"]; [c encodeObject:held forKey:@"h"]; } - (id)initWithCoder:(NSCoder *)c { if ((self = [super init])) { n = [[c decodeObjectForKey:@"n"] retain]; held = [[c decodeObjectForKey:@"h"] retain]; } return self; } @end
int main(void) { NSAutoreleasePool *pool = [NSAutoreleasePool new];
P("enumerator", N(a); NSMutableArray *m = [[NSMutableArray alloc] initWithObjects:a, nil]; [a release]; NSEnumerator *e = [m objectEnumerator]; [m release]; printf(". "); T *x; while ((x = [e nextObject])) printf("%s ", [[x n] UTF8String]));
P("fast", N(a); N(b); NSMutableSet *s = [[NSMutableSet alloc] initWithObjects:a, b, nil]; [a release]; [b release]; int k = 0; for (T *x in s) k += [[x n] length]; printf("%d ", k); [s release]; printf(". "));
P("allObjects", N(a); NSSet *s = [[NSSet alloc] initWithObjects:a, nil]; [a release]; NSArray *l = [[s allObjects] retain]; [s release]; printf(". "); [l release]);
P("deepcopy", N(a); NSArray *s = [[NSArray alloc] initWithObjects:a, nil]; [a release]; NSArray *d = [[NSArray alloc] initWithArray:s copyItems:YES]; [s release]; printf(". "); [d release]);
P("keysorted", N(b); N(a); NSDictionary *d = [[NSDictionary alloc] initWithObjectsAndKeys:a, @"1", b, @"2", nil]; [a release]; [b release]; NSArray *k = [d keysSortedByValueUsingSelector:@selector(compare:)]; printf("%s ", [[k componentsJoinedByString:@""] UTF8String]); [d release]; printf(". "));
P("archive", C *c = [[C alloc] init]; c->n = @"c"; C *i = [[C alloc] init]; i->n = @"i"; c.other = i; [i release]; NSData *d = [NSKeyedArchiver archivedDataWithRootObject:c]; [c release]; printf(". "); C *x = [[NSKeyedUnarchiver unarchiveObjectWithData:d] retain]; printf("%s ", [[[x other] n] UTF8String]); NSAutoreleasePool *q = [NSAutoreleasePool new]; [q drain]; [x release]);
P("block", N(a); void (^b)(void) = [^{ [a n]; } copy]; [a release]; void (^c)(void) = [b copy]; [b release]; printf(". "); c(); [c release]; printf(". "));
P("blockvar", N(a); __block T *w = a; void (^b)(void) = [^{ [w n]; } copy]; [a release]; printf(". "); [b release]);
P("blocks2", N(a); NSMutableArray *l = [NSMutableArray new]; for (int i = 0; i < 2; i++) { id b = [^{ [a n]; } copy]; [l addObject:b]; [b release]; } [a release]; [l removeLastObject]; printf(". "); [l release]);
P("nestblock", N(a); void (^o)(void) = [^{ void (^i)(void) = [^{ [a n]; } copy]; i(); [i release]; } copy]; [a release]; o(); printf(". "); [o release]);
P("async", N(a); dispatch_queue_t q = dispatch_queue_create("q", NULL); dispatch_group_t g = dispatch_group_create(); dispatch_group_async(g, q, ^{ [a n]; }); [a release]; dispatch_group_wait(g, DISPATCH_TIME_FOREVER); dispatch_sync(q, ^{}); usleep(2000); printf(". "); dispatch_release(g); dispatch_release(q));
P("each", N(a); NSArray *l = [[NSArray alloc] initWithObjects:a, a, nil]; [a release]; [l enumerateObjectsUsingBlock:^(T *x, NSUInteger i, BOOL *s) { [T t:@"tmp"]; }]; printf(". "); [l release]);
P("map", NSArray *r = [[NSArray alloc] initWithObjects:[T t:@"p"], [T t:@"q"], nil]; NSArray *v = [r valueForKey:@"n"]; [r release]; printf("%s . ", [[v componentsJoinedByString:@"/"] UTF8String]));
P("collect", N(a); N(b); a.other = b; [b release]; NSArray *l = [[NSArray alloc] initWithObjects:a, nil]; [a release]; NSArray *o = [[l valueForKeyPath:@"@unionOfObjects.other"] retain]; [l release]; printf(". "); [o release]);
P("cycle", N(a); N(b); a.other = b; b.other = a; a.other = nil; [b release]; printf(". "); [a release]; printf(". "));
P("chain", N(a); N(b); N(c); a.other = b; b.other = c; [c release]; [b release]; [a release]; printf(". "));
P("runtime", id o = class_createInstance([T class], 0); ((T *)o)->n = @"rt"; [o release]; printf(". "));
P("string", N(a); NSString *s = [[NSString alloc] initWithFormat:@"%@", [a n]]; [a release]; printf("%s . ", [s UTF8String]); [s release]);
P("attr", N(a); NSAttributedString *s = [[NSAttributedString alloc] initWithString:@"xy" attributes:[NSDictionary dictionaryWithObject:a forKey:@"k"]]; [a release]; printf(". "); NSMutableAttributedString *m = [s mutableCopy]; [s release]; [m removeAttribute:@"k" range:NSMakeRange(0, 1)]; printf(". "); [m removeAttribute:@"k" range:NSMakeRange(1, 1)]; printf(". "); [m release]);
P("value", N(a); NSValue *v = [NSValue valueWithNonretainedObject:a]; [a release]; printf("%d . ", v != nil));
P("hashtable", N(a); NSHashTable *h = [[NSHashTable alloc] initWithOptions:NSPointerFunctionsStrongMemory capacity:0]; [h addObject:a]; [a release]; [h removeObject:a]; printf(". "); [h release]);
P("dictenum", N(a); NSMutableDictionary *d = [NSMutableDictionary new]; [d setObject:a forKey:@"k"]; [a release]; [d enumerateKeysAndObjectsUsingBlock:^(id k, id o, BOOL *s) { [o n]; }]; [d addEntriesFromDictionary:[NSDictionary dictionaryWithObject:[T t:@"new"] forKey:@"k"]]; printf(". "); [d release]);
[pool drain]; return 0; }
