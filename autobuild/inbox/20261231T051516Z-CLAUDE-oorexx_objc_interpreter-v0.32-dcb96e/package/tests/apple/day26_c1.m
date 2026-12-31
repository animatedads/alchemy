// -fno-objc-arc  blocks under manual retain: Block_copy, __block not kept, handlers stored, a promise class, an event emitter, a lazy sequence
#import <Foundation/Foundation.h>
#import <Block.h>
typedef void (^Handler)(id value, NSError *err); typedef id (^Mapper)(id);
static int alive;
@interface Tracked : NSObject { NSString *name; } - (id)initWithName:(NSString *)n; - (NSString *)name; @end
@implementation Tracked - (id)initWithName:(NSString *)n { if ((self = [super init])) { name = [n copy]; alive++; } return self; } - (void)dealloc { alive--; printf("~%s ", [name UTF8String]); [name release]; [super dealloc]; } - (NSString *)name { return name; } @end
@interface Promise : NSObject { NSMutableArray *handlers; id value; NSError *error; BOOL done; } + (Promise *)promise; - (void)resolve:(id)v; - (void)reject:(NSError *)e; - (Promise *)then:(Mapper)m; - (Promise *)orElse:(Mapper)m; - (void)always:(Handler)h; @end
@implementation Promise
+ (Promise *)promise { return [[[self alloc] init] autorelease]; }
- (id)init { if ((self = [super init])) handlers = [[NSMutableArray alloc] init]; return self; }
- (void)dealloc { [handlers release]; [value release]; [error release]; [super dealloc]; }
- (void)settle:(id)v :(NSError *)e { if (done) return; done = YES; value = [v retain]; error = [e retain]; NSArray *h = [[handlers copy] autorelease]; [handlers removeAllObjects]; for (Handler b in h) b(value, error); }
- (void)resolve:(id)v { [self settle:v :nil]; } - (void)reject:(NSError *)e { [self settle:nil :e]; }
- (void)always:(Handler)h { if (done) { h(value, error); return; } Handler c = [h copy]; [handlers addObject:c]; [c release]; }
- (Promise *)then:(Mapper)m { Promise *p = [Promise promise]; [self always:^(id v, NSError *e) { if (e) { [p reject:e]; return; } @try { id r = m(v); if ([r isKindOfClass:[Promise class]]) [r always:^(id v2, NSError *e2) { e2 ? [p reject:e2] : [p resolve:v2]; }]; else [p resolve:r]; } @catch (NSException *x) { [p reject:[NSError errorWithDomain:[x name] code:7 userInfo:nil]]; } }]; return p; }
- (Promise *)orElse:(Mapper)m { Promise *p = [Promise promise]; [self always:^(id v, NSError *e) { [p resolve:e ? m(e) : v]; }]; return p; }
@end
@interface Emitter : NSObject { NSMutableDictionary *subs; } - (id)on:(NSString *)ev do:(void (^)(id))b; - (void)off:(id)token; - (NSUInteger)emit:(NSString *)ev with:(id)x; @end
@implementation Emitter - (id)init { self = [super init]; subs = [NSMutableDictionary new]; return self; } - (void)dealloc { [subs release]; [super dealloc]; }
- (id)on:(NSString *)ev do:(void (^)(id))b { NSMutableArray *l = [subs objectForKey:ev]; if (!l) [subs setObject:l = [NSMutableArray array] forKey:ev]; id c = [[b copy] autorelease]; [l addObject:c]; return c; }
- (void)off:(id)token { [subs enumerateKeysAndObjectsUsingBlock:^(id k, id l, BOOL *stop) { NSUInteger n = [l count]; [l removeObjectIdenticalTo:token]; *stop = [l count] < n; }]; }
- (NSUInteger)emit:(NSString *)ev with:(id)x { NSArray *l = [NSArray arrayWithArray:[subs objectForKey:ev]]; for (void (^b)(id) in l) b(x); return [l count]; } @end
static int (^adder(int by))(int) { return [[^(int x) { return x + by; } copy] autorelease]; }
typedef int (^Gen)(void); static Gen squares(void) { __block int i = 0; return Block_copy(^{ i++; return i * i; }); }
int main(void) { NSAutoreleasePool *pool = [NSAutoreleasePool new];
 { Tracked *t = [[Tracked alloc] initWithName:@"kept"], *u = [[Tracked alloc] initWithName:@"loose"]; __block Tracked *w = u; void (^b)(void) = [^{ printf("%s %d ", [[t name] UTF8String], w != nil); } copy]; printf("%lu %lu ", (unsigned long)[t retainCount], (unsigned long)[u retainCount]); [t release]; [u release]; w = nil; b(); [b release]; printf("alive %d\n", alive); }
 { Promise *p = [Promise promise]; NSMutableArray *log = [NSMutableArray array]; Promise *later = [Promise promise]; [[[[[p then:^id(id v) { [log addObject:v]; return [NSNumber numberWithInt:[v intValue] * 2]; }] then:^id(id v) { [log addObject:v]; return later; }] then:^id(id v) { [log addObject:v]; [NSException raise:@"Boom" format:@"no"]; return nil; }] orElse:^id(id e) { return [NSString stringWithFormat:@"%@/%ld", [e domain], (long)[e code]]; }] always:^(id v, NSError *e) { [log addObject:v ?: @"nil"]; }]; [p resolve:@"21"]; [p resolve:@"22"]; printf("%lu ", (unsigned long)[log count]); [later resolve:@"late"]; printf("%s\n", [[log componentsJoinedByString:@","] UTF8String]); }
 { Emitter *e = [Emitter new]; __block int total = 0; id a = [e on:@"n" do:^(id x) { total += [x intValue]; }]; __block id once = nil; once = [e on:@"n" do:^(id x) { total += 100; [e off:once]; }]; [e on:@"m" do:^(id x) { total = -total; }]; printf("%lu ", [e emit:@"n" with:@"5"]); printf("%lu ", [e emit:@"n" with:@"6"]); [e off:a]; printf("%lu %lu %lu %d\n", [e emit:@"n" with:@"7"], [e emit:@"m" with:nil], [e emit:@"zz" with:nil], total); [e release]; }
 { int (^f)(int) = adder(3), (^g)(int) = adder(f(4)); Gen s = squares(); s(); s(); printf("%d %d %d\n", f(1), g(1), s()); Block_release(s); }
 { NSMutableArray *bs = [NSMutableArray array]; int i; for (i = 0; i < 3; i++) { Tracked *t = [[Tracked alloc] initWithName:[NSString stringWithFormat:@"t%d", i]]; [bs addObject:[[^{ return (id)[t name]; } copy] autorelease]]; [t release]; } for (id (^b)(void) in bs) printf("%s ", [b() UTF8String]); [bs removeAllObjects]; printf("| %d\n", alive); }
 [pool drain]; printf("%d\n", alive); return 0; }
