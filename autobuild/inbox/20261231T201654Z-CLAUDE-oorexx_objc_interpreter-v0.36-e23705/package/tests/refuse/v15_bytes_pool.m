// expect USE_AFTER_FREE 4 arc
#import <Foundation/Foundation.h>
int main(void) {
  const char *p; @autoreleasepool { p = [[@"abc" dataUsingEncoding:4] bytes]; } printf("%c\n", p[0]);
  return 0;
}
