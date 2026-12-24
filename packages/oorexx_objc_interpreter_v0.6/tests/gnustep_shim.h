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
#define SKIP(...) { printf("skipped\n"); }
#define NEEDS(...) { }
