#define PASS(e, ...) { if (e) { printf("ok\n"); } else { printf("FAIL %d: ", __LINE__); printf(__VA_ARGS__); printf("\n"); } }
#define PASS_EQUAL(a, b, ...) { id _x = (a); id _y = (b); if (_x == _y || [_x isEqual: _y]) { printf("ok\n"); } else { printf("FAIL %d: ", __LINE__); printf(__VA_ARGS__); printf("\n"); } }
#define PASS_EXCEPTION(c, n, ...) @try { c; printf("FAIL %d: nothing thrown\n", __LINE__); } @catch (NSException *_e) { id _n = (n); if (_n == nil || [[_e name] isEqual: _n]) { printf("ok\n"); } else { printf("FAIL %d: other exception\n", __LINE__); } }
#define PASS_RUNS(c, ...) @try { c; printf("ok\n"); } @catch (NSException *_e) { printf("FAIL %d: thrown\n", __LINE__); }
#define START_SET(...) @autoreleasepool {
#define END_SET(...) }
#define ENTER_POOL @autoreleasepool {
#define LEAVE_POOL }
#define NS_DURING @try {
#define NS_HANDLER } @catch (NSException *localException) {
#define NS_ENDHANDLER }
#define AUTORELEASE(x) [(x) autorelease]
#define RELEASE(x) [(x) release]
#define RETAIN(x) [(x) retain]
#define DESTROY(x) { [x release]; x = nil; }
#define ASSIGN(a, b) { id _o = a; a = [(b) retain]; [_o release]; }
#define CREATE_AUTORELEASE_POOL(x) NSAutoreleasePool *x = [NSAutoreleasePool new]
#define GS_USE_LIBXML 1
#define GSPrintf(f, ...) fputs([[NSString stringWithFormat: __VA_ARGS__] UTF8String], f)
#define SKIP(...) { printf("skipped\n"); }
#define NEEDS(...) { }
#define DEALLOC [super dealloc];
#define NEED(...) __VA_ARGS__
#define OMIT(...) { }
#define TEST_FOR_CLASS(n, x, ...) PASS([x isKindOfClass: NSClassFromString(n)], __VA_ARGS__)
#define TEST_STRING(c, ...) { NSString *_s = (c); PASS(_s != nil && [_s length] > 0, __VA_ARGS__) }
#define PASS_MATCH PASS_EQUAL
#define ASSIGNCOPY(a, b) { id _o = a; a = [(b) copy]; [_o release]; }
#define RECREATE_AUTORELEASE_POOL(x) { [x release]; x = [NSAutoreleasePool new]; }
#define EQ(x, y) (fabs((x) - (y)) < 0.000001)
#define POBJECT(x) [[(x) description] UTF8String]
#define ARP(x) NSAutoreleasePool *x = [NSAutoreleasePool new]
static BOOL testHopeful = NO;
static void pass(int p, const char *f, ...) { printf(p ? "ok\n" : "FAIL: %s\n", f); }
static void test_alloc_only(NSString *n) { Class c = NSClassFromString(n); PASS(c != Nil, "class exists") id o = [c alloc]; PASS([o isKindOfClass: c], "alloc") }
static void test_alloc(NSString *n) { Class c = NSClassFromString(n); PASS(c != Nil, "class exists") id o = [[[c alloc] init] autorelease]; PASS([o isKindOfClass: c], "alloc and init") o = [[c new] autorelease]; PASS([o isKindOfClass: c], "new") }
static void test_NSObject(NSString *n, NSArray *l) { Class c = NSClassFromString(n); NSUInteger i; for (i = 0; i < [l count]; i++) { id o = [l objectAtIndex: i]; PASS([o isKindOfClass: c], "its class") PASS([o isEqual: o], "equals itself") PASS([o hash] == [o hash], "one hash") PASS([o conformsToProtocol: @protocol(NSObject)], "NSObject") PASS([[o description] length] > 0, "a description") PASS([o respondsToSelector: @selector(hash)], "responds") PASS([o self] == o, "self") } }
static void test_keyed_NSCoding(NSArray *l) { NSUInteger i; for (i = 0; i < [l count]; i++) { id o = [l objectAtIndex: i]; id b = [NSKeyedUnarchiver unarchiveObjectWithData: [NSKeyedArchiver archivedDataWithRootObject: o]]; PASS([b isEqual: o], "equal after an archive") } }
static void test_NSCoding(NSArray *l) { test_keyed_NSCoding(l); }
static void test_NSCopying(NSString *n, NSString *m, NSArray *l, BOOL r, BOOL z) { NSUInteger i; for (i = 0; i < [l count]; i++) { id o = [l objectAtIndex: i]; id c = [[o copy] autorelease]; PASS([c isKindOfClass: NSClassFromString(n)], "class of a copy") PASS([c isEqual: o], "a copy is equal") } }
static void test_NSMutableCopying(NSString *n, NSString *m, NSArray *l) { NSUInteger i; for (i = 0; i < [l count]; i++) { id o = [l objectAtIndex: i]; id c = [[o mutableCopy] autorelease]; PASS([c isKindOfClass: NSClassFromString(m)], "class of a mutable copy") PASS([c isEqual: o], "a mutable copy is equal") PASS(c != o, "another object") } }
static void NSDecimalFromString(NSDecimal *r, NSString *s, NSDictionary *l) { *r = [[NSDecimalNumber decimalNumberWithString: s] decimalValue]; }
static void NSDecimalFromComponents(NSDecimal *r, unsigned long long m, short e, BOOL n) { *r = [[NSDecimalNumber decimalNumberWithMantissa: m exponent: e isNegative: n] decimalValue]; }
static double NSDecimalDouble(NSDecimal *r) { return [[NSDecimalNumber decimalNumberWithDecimal: *r] doubleValue]; }
