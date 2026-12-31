// expect USE_AFTER_FREE 4 mrc
#import <Foundation/Foundation.h>
int main(void) {
  NSData *d = [[NSData alloc] initWithBytes:"abc" length:3]; const char *p = d.bytes; [d release]; printf("%c\n", p[0]);
  return 0;
}
