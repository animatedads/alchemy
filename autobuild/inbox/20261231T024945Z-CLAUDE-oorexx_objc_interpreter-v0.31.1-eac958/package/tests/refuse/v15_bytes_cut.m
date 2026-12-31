// expect DANGLING 4 arc
#import <Foundation/Foundation.h>
int main(void) {
  @autoreleasepool { NSMutableData *d = [NSMutableData dataWithLength:4]; char *p = d.mutableBytes; [d setLength:2]; p[3] = 1; }
  return 0;
}
