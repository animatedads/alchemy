#import <Foundation/Foundation.h>
#include <dispatch/dispatch.h>
#import <objc/message.h>
#import <objc/runtime.h>
@protocol Plugin <NSObject> + (NSString *)name; - (NSString *)run:(NSString *)x; @end
@interface Upper : NSObject <Plugin> @end @implementation Upper + (NSString *)name { return @"upper"; } - (NSString *)run:(NSString *)x { return x.uppercaseString; } @end
@interface Rev : NSObject <Plugin> @end @implementation Rev + (NSString *)name { return @"rev"; } - (NSString *)run:(NSString *)x { NSUInteger n = x.length; unichar *b = malloc(n * sizeof(unichar)); [x getCharacters:b range:NSMakeRange(0, n)]; for (NSUInteger i = 0; i < n / 2; i++) { unichar t = b[i]; b[i] = b[n - 1 - i]; b[n - 1 - i] = t; } return [[NSString alloc] initWithCharactersNoCopy:b length:n freeWhenDone:YES]; } @end
@interface Fsm : NSObject @property (nonatomic, copy) NSString *state; - (void)on:(NSString *)e from:(NSString *)a to:(NSString *)b; - (BOOL)fire:(NSString *)e; @end
@implementation Fsm { NSMutableDictionary<NSString *, NSMutableDictionary<NSString *, NSString *> *> *_t; } - (instancetype)init { if ((self = [super init])) { _t = [NSMutableDictionary dictionary]; _state = @"draft"; } return self; } - (void)on:(NSString *)e from:(NSString *)a to:(NSString *)b { if (!_t[a]) _t[a] = [NSMutableDictionary dictionary]; _t[a][e] = b; } - (BOOL)fire:(NSString *)e { NSString *n = _t[_state][e]; if (!n) return NO; self.state = n; return YES; } @end
@interface Bus : NSObject + (Bus *)main; - (void)on:(NSString *)n target:(id)t action:(SEL)a; - (void)post:(NSString *)n with:(id)x; @end
@implementation Bus { NSMutableDictionary *_m; } + (Bus *)main { static dispatch_once_t o; static Bus *b; dispatch_once(&o, ^{ b = [Bus new]; b->_m = [NSMutableDictionary new]; }); return b; }
- (void)on:(NSString *)n target:(id)t action:(SEL)a { NSMutableArray *l = _m[n] ?: (_m[n] = [NSMutableArray new]); [l addObject:@[[NSValue valueWithNonretainedObject:t], NSStringFromSelector(a)]]; } - (void)post:(NSString *)n with:(id)x { for (NSArray *p in [_m[n] copy]) { id t = [p[0] nonretainedObjectValue]; SEL s = NSSelectorFromString(p[1]);
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Warc-performSelector-leaks"
 [t performSelector:s withObject:x];
#pragma clang diagnostic pop
 } } @end
@interface H : NSObject @end @implementation H - (void)got:(id)x { NSLog(@"got %@", x); } @end
@interface Cfg : NSObject @end @implementation Cfg + (BOOL)resolveInstanceMethod:(SEL)s { if (s == NSSelectorFromString(@"port")) { class_addMethod(self, s, imp_implementationWithBlock(^int(id me) { return 8080; }), "i@:"); return YES; } return [super resolveInstanceMethod:s]; } @end
#define SWAP(a, b) do { __typeof__(a) _t = (a); (a) = (b); (b) = _t; } while (0)
#define STR(x) #x
#define XSTR(x) STR(x)
int main(void) { @autoreleasepool {
 NSMutableDictionary *reg = [NSMutableDictionary new]; for (Class c in @[Upper.class, Rev.class]) if ([c conformsToProtocol:@protocol(Plugin)]) reg[[c name]] = [c new]; NSString *s = @"abc"; for (NSString *k in @[@"rev", @"upper"]) s = [reg[k] run:s]; printf("%s\n", s.UTF8String);
 Fsm *f = [Fsm new]; [f on:@"submit" from:@"draft" to:@"sent"]; [f on:@"ok" from:@"sent" to:@"done"]; printf("%d%d%d %s\n", [f fire:@"ok"], [f fire:@"submit"], [f fire:@"ok"], f.state.UTF8String); H *h = [H new]; [[Bus main] on:@"x" target:h action:@selector(got:)]; [[Bus main] post:@"x" with:@{@"a": @[@1, @2.5, @"s p", @NO]}];
 printf("%d\n", ((int (*)(id, SEL))objc_msgSend)([Cfg new], NSSelectorFromString(@"port"))); int a = 1, b = 2; SWAP(a, b); printf("%d%d %s\n", a, b, XSTR(__LINE__)); unsigned n; Method *ms = class_copyMethodList(Fsm.class, &n); int c = 0; for (unsigned i = 0; i < n; i++) if ([NSStringFromSelector(method_getName(ms[i])) hasPrefix:@"f"]) c++; free(ms); printf("%d\n", c);
 NSError *(^mk)(int) = ^(int x) { return [NSError errorWithDomain:NSPOSIXErrorDomain code:x userInfo:@{NSLocalizedDescriptionKey: @"bad", NSLocalizedRecoverySuggestionErrorKey: @"retry"}]; }; NSError *e = mk(5); printf("%s %s\n", e.localizedDescription.UTF8String, e.localizedRecoverySuggestion.UTF8String); NSLog(@"%@", e.userInfo[NSLocalizedDescriptionKey]);
 switch ((int)s.length) { case 0: puts("none"); break; case 1 ... 5: { NSString *q = @"few"; puts(q.UTF8String); break; } default: puts("many"); } goto end; puts("skipped"); end: puts("end"); NSCAssert(a == 2, @"a is %d", a); NSCParameterAssert(b); assert(a > b);
 } return 0; }
