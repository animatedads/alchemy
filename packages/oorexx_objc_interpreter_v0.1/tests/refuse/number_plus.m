// expect TYPE 3
#import <Foundation/Foundation.h>
int main() { @autoreleasepool { NSNumber *a = @1; NSNumber *b = @(a + 1); NSLog(@"%@", b); } return 0; }
