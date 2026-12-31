// expect OVER_RELEASE 5
#import <Foundation/Foundation.h>
int main() { @autoreleasepool {
  NSMutableArray *a = [NSMutableArray array];
  [a release]; }
  return 0; }
