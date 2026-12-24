// expect NULL_POINTER 7
#import <Foundation/Foundation.h>
@interface A : NSObject { @public int n; } @end
@implementation A
@end
int main() { @autoreleasepool { A *a = nil;
  a->n = 3; } return 0; }
