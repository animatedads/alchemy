// expect NSRangeException 4
#import <Foundation/Foundation.h>
int main() { @autoreleasepool { NSArray *a = @[@1, @2];
  NSLog(@"%@", a[2]); } return 0; }
