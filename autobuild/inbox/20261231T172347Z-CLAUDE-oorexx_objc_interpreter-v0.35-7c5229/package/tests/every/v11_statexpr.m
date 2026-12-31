#import <Foundation/Foundation.h>
#include <stdio.h>
#define FIRST(a) ({ NSArray *_t = (a); if (_t.count == 0) return -1; [_t[0] intValue]; })
#define weakify(x) __weak typeof(x) weak_##x = x
#define strongify(x) __strong typeof(weak_##x) x = weak_##x
#define NSStringize(x) @#x
#define KEY(o, k) ((void)(NO && ((void)o.k, NO)), @#k)
static int first(NSArray *a) { int v = FIRST(a); return v * 2; } static int scan(void) { int t = 0; for (int i = 0; i < 5; i++) { t += ({ if (i == 1) continue; if (i == 4) break; i; }); } return t; }
int main(void) { @autoreleasepool { printf("%d %d\n", first(@[@4]), first(@[])); printf("%d\n", scan()); NSObject *o = [NSObject new]; weakify(o); void (^b)(void) = ^{ strongify(o); printf("%d\n", o != nil); }; b(); printf("%s\n", KEY(@"x", length).UTF8String); NSString *s = @"a"; NSString *r = s.length > 3 ? @"long" : s.length ? @"short" : @"none"; printf("%s\n", r.UTF8String); id z = nil; printf("%s\n", ((NSString *)(z ?: @"dflt")).UTF8String); int a = 1, b2 = 2; a ^= b2 ^= a ^= b2; printf("%d\n", b2); goto end; end: printf("end\n"); } return 0; }
