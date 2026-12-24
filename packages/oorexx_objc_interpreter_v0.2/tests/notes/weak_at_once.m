// expect WEAK_AT_ONCE 4
#import <Foundation/Foundation.h>
int main() { @autoreleasepool {
  __weak NSObject *w = [[NSObject alloc] init];
  printf("%d\n", w == nil); } return 0; }
