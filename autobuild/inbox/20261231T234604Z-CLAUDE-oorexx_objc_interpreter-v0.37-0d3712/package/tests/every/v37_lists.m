// class_copyMethodList with categories: what was added last, the last category, then the class; a replaced method is still there and is changed by itself
#import <Foundation/Foundation.h>
#import <objc/runtime.h>
typedef int (*F)(id, SEL);
@interface A : NSObject
@property (nonatomic) int p;
- (int) x; - (int) y;
@end
@interface A (One) - (int) o1; @end
@implementation A (One)
- (int) o1 { return 11; } - (int) x { return 10; }
@end
@implementation A
- (int) x { return 1; } - (int) y { return 2; }
@end
@interface A (Two) - (int) t1; @end
@implementation A (Two)
- (int) t1 { return 21; } - (int) x { return 20; } - (int) y { return 22; }
@end
static int added(id s, SEL c) { return 99; }
static void show(const char *w, Class c) { unsigned n = 0; Method *l = class_copyMethodList(c, &n); printf("%s %u:", w, n);
  for (unsigned i = 0; i < n; i++) { const char *s = sel_getName(method_getName(l[i])); printf(" %s", s); if (strlen(s) < 3 && s[0] != 'p') printf("=%d", ((F)method_getImplementation(l[i]))(nil, method_getName(l[i]))); }
  printf("\n"); free(l); }
int main(void) { @autoreleasepool {
  A *a = [A new]; printf("%d %d %d %d\n", [a x], [a y], [a o1], [a t1]); show("start", [A class]);
  unsigned n = 0; Method *l = class_copyMethodList([A class], &n); int seen = 0;
  Method live = class_getInstanceMethod([A class], @selector(x)); Method last = NULL;
  for (unsigned i = 0; i < n; i++) if (sel_isEqual(method_getName(l[i]), @selector(x))) { seen++; if (l[i] == live) printf("live is x number %d\n", seen); last = l[i]; }
  F old = (F)method_getImplementation(last); printf("original %d\n", old(a, @selector(x)));
  method_setImplementation(last, (IMP)added); printf("hidden one changed: %d\n", [a x]);
  method_exchangeImplementations(live, last); printf("exchanged: %d\n", [a x]);
  free(l);
  printf("add x %d add q %d\n", class_addMethod([A class], @selector(x), (IMP)added, "i@:"), class_addMethod([A class], sel_registerName("q"), (IMP)added, "i@:"));
  show("after", [A class]);
  class_replaceMethod([A class], @selector(y), (IMP)added, "i@:"); show("replaced", [A class]);
} return 0; }
