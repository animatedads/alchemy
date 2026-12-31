#import <Foundation/Foundation.h>
#import <objc/runtime.h>
static int second(void) {
  Ivar v = NULL; objc_property_t p = NULL; Method m = nil;
  printf("%d %d %d\n", v == NULL, p == NULL, m == NULL);
  return 0;
}
int main(void) {
  @autoreleasepool {
    Method m = NULL;
    printf("%d %d\n", method_getName(m) == NULL, method_getImplementation(m) == NULL);
    printf("%d\n", method_setImplementation(m, NULL) == NULL);
  }
  return second();
}
