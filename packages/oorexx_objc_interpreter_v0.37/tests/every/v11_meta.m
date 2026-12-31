/* the class of a class, protocols asked at run time, super.name, an extra argument as C writes it */
#import <Foundation/Foundation.h>
#import <objc/runtime.h>
#include <stdarg.h>
@protocol Base
typedef struct { short lo; int hi; } Pair;
- (int)one:(int)a;
+ (void)two;
@optional
- (Pair)three:(const char *)s;
@property int width;
@end
@protocol Wide <Base> @end
@interface Shape : NSObject { int bits:5; unsigned rest:3; }
@property int side;
- (int)sum:(int)first, int second, ...;
+ (NSString *)kind;
@end
@implementation Shape
- (int)sum:(int)first, int second, ... { va_list l; va_start(l, second); int s = first + second, x; while ((x = va_arg(l, int)) >= 0) s += x; va_end(l); return s; }
+ (NSString *)kind { return NSStringFromClass(self); }
- (void)fill { bits = -3; rest = 6; }
- (int)shown { return bits * 10 + (int)rest; }
@end
@interface Square : Shape <Wide> @end
@implementation Square
@synthesize width;
- (int)one:(int)a { return a + 1; }
+ (void)two { puts("two"); }
- (void)setSide:(int)s { super.side = s * 2; }
- (int)grow { super.side += 5; super.side++; return super.side; }
@end
typedef Square Quad;
@compatibility_alias Kwadrat Quad;
int main(void) { @autoreleasepool {
  Class c = [Square class], m = object_getClass(c);
  printf("%d %d %s %d\n", class_isMetaClass(c), class_isMetaClass(m), class_getName(m), m == objc_getMetaClass("Square"));
  printf("%d %d\n", class_getSuperclass(m) == object_getClass([Shape class]), object_getClass(object_getClass(m)) == object_getClass(m));
  Method k = class_getInstanceMethod(m, @selector(kind)), k2 = class_getClassMethod(c, @selector(kind));
  printf("%d %s %d\n", k == k2, sel_getName(method_getName(k)), class_getInstanceMethod(c, @selector(kind)) == NULL);
  struct objc_method_description d = protocol_getMethodDescription(@protocol(Base), @selector(one:), YES, YES);
  printf("%s %s\n", sel_getName(d.name), d.types);
  d = protocol_getMethodDescription(@protocol(Base), @selector(three:), YES, YES); printf("%d\n", d.name == NULL);
  d = protocol_getMethodDescription(@protocol(Base), @selector(three:), NO, YES); printf("%s\n", d.types);
  unsigned n; struct objc_method_description *l = protocol_copyMethodDescriptionList(@protocol(Base), YES, NO, &n); printf("%u %s\n", n, sel_getName(l[0].name)); free(l);
  printf("%s %d %d\n", protocol_getName(@protocol(Wide)), protocol_isEqual(@protocol(Wide), objc_getProtocol("Wide")), protocol_conformsToProtocol(@protocol(Wide), @protocol(Base)));
  Kwadrat *q = [[Kwadrat alloc] init]; q.side = 4; q.width = 7; [q fill];
  printf("%d %d %d %d\n", q.side, [q grow], q.width, [q shown]);
  printf("%d %s\n", [q sum:1, 2, 3, 4, -1], [[Quad kind] UTF8String]);
  @try { @throw nil; } @catch (NSException *e) { puts("no"); } @catch (id e) { printf("nil caught %d\n", e == nil); }
  id x = q; int hits = 0; for (x in @[@1, @2]) hits++; printf("%d %d\n", hits, x == nil);
  Pair p = { .hi = 9 }; printf("%d %s %s\n", p.hi, @encode(Pair), @encode(Pair *));
} return 0; }
