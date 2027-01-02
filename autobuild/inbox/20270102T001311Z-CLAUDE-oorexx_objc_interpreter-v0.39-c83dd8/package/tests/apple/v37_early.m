// a category written above its class wins all the same. Apple: the class's +load comes before the category's (GNUstep has it the other way), and a written setter is listed once
#import <Foundation/Foundation.h>
#import <objc/runtime.h>
typedef int (*F)(id, SEL);
@interface B : NSObject { NSString *s; }
@property (nonatomic, strong) NSString *zoo; @property (nonatomic) int b;
- (int) x; - (int) a; + (int) c;
@end
@interface B (Early) @end
@implementation B (Early)
+ (void) load { printf("load Early\n"); }
- (int) x { return 10; } + (int) c { return 70; } - (int) b { return 71; }
@end
@implementation B
@synthesize b;
- (int) x { return 1; }  - (int) a { return 2; } + (int) c { return 7; }
- (void) setZoo: (NSString *) z { _zoo = z; }
+ (void) load { printf("load B\n"); }
@end
static void show(const char *w, Class c) { unsigned n = 0; Method *l = class_copyMethodList(c, &n); printf("%s %u:", w, n);
  for (unsigned i = 0; i < n; i++) printf(" %s", sel_getName(method_getName(l[i]))); printf("\n"); free(l); }
static int added(id s, SEL c) { return 99; }
int main(void) { @autoreleasepool {
  B *b = [B new]; printf("%d %d %d %d\n", [b x], [b a], [B c], [b b]); show("B", [B class]); show("meta", object_getClass([B class]));
  class_addMethod(object_getClass([B class]), sel_registerName("m1"), (IMP)added, "i@:"); class_addMethod(object_getClass([B class]), sel_registerName("m2"), (IMP)added, "i@:"); show("meta", object_getClass([B class]));
  Class k = objc_allocateClassPair([B class], "K", 0); class_addMethod(k, sel_registerName("k1"), (IMP)added, "i@:"); class_addMethod(k, sel_registerName("k2"), (IMP)added, "i@:"); objc_registerClassPair(k); show("K", k);
} return 0; }
