// expect NIL_IN_LIST 4
#import <Foundation/Foundation.h>
int main() { @autoreleasepool { NSString *n = nil;
  printf("%lu\n", (unsigned long)[NSArray arrayWithObjects:@1, n, @3, nil].count); } return 0; }
