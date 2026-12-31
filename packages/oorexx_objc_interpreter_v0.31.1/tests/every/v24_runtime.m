#import <Foundation/Foundation.h>
#import <objc/runtime.h>
#include <stdlib.h>
@protocol Late - (void)x; @end
@interface P : NSObject @property (nonatomic, copy, readonly) NSString *a; @property (atomic) int b; - (double)f:(int)i with:(id)o; @end
@implementation P - (double)f:(int)i with:(id)o { return i; } @end
static void r(NSRect x) { printf("%s\n", NSStringFromRect(x).UTF8String); }
int main(void) { @autoreleasepool {
  NSRect a = NSMakeRect(1.5, 2.25, 10, 5), b = NSMakeRect(8, 4, 10.5, 9), e = NSMakeRect(3, 3, 0, 4);
  r(NSUnionRect(a, b)); r(NSIntersectionRect(a, b)); r(NSUnionRect(a, e)); r(NSIntersectionRect(a, NSMakeRect(50, 50, 1, 1))); r(NSIntegralRect(a)); r(NSIntegralRect(e)); printf("%d %d %d %d\n", NSIsEmptyRect(e), NSContainsRect(b, NSMakeRect(9, 5, 1, 1)), NSContainsRect(a, b), NSContainsRect(a, a)); r(NSRectFromString(@"{{1, 2}, {3.5, 4}}"));
  objc_property_t p = class_getProperty([P class], "a"); char *t = property_copyAttributeValue(p, "T"), *v = property_copyAttributeValue(p, "V"), *no = property_copyAttributeValue(p, "S"); printf("%s %s %d\n", t, v, no == NULL); free(t); free(v);
  unsigned n = 0; objc_property_attribute_t *l = property_copyAttributeList(p, &n); for (unsigned i = 0; i < n; i++) printf("%s=%s ", l[i].name, l[i].value); puts(""); free(l);
  Method m = class_getInstanceMethod([P class], @selector(f:with:)); char *q = method_copyReturnType(m), *w = method_copyArgumentType(m, 2), *z = method_copyArgumentType(m, 3); printf("%s %s %s %d\n", q, w, z, method_copyArgumentType(m, 9) == NULL); free(q); free(w); free(z); char bf[8]; method_getReturnType(m, bf, sizeof bf); puts(bf);
  printf("%d", class_conformsToProtocol([P class], @protocol(Late))); printf("%d", class_addProtocol([P class], @protocol(Late))); printf("%d%d\n", class_addProtocol([P class], @protocol(Late)), [P conformsToProtocol:@protocol(Late)]);
  class_setVersion([P class], 7); printf("%d %d\n", class_getVersion([P class]), class_getVersion([NSObject class]) == 0); static char k; objc_setAssociatedObject([P class], &k, [NSMutableArray arrayWithObject:@"z"], OBJC_ASSOCIATION_RETAIN); printf("%s\n", [[objc_getAssociatedObject([P class], &k) lastObject] UTF8String]); objc_setAssociatedObject([P class], &k, nil, OBJC_ASSOCIATION_RETAIN);
  char h[6] = "hello"; NSString *s = @(h); h[0] = 'j'; printf("%s\n", s.UTF8String);
} return 0; }
