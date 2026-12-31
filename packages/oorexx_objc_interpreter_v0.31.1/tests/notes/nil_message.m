// expect NIL_MESSAGE 5
#import <Foundation/Foundation.h>
int main() { @autoreleasepool {
  NSMutableArray *a;
  [a addObject:@1];
  printf("%lu\n", (unsigned long)a.count); } return 0; }
