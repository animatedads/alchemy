// expect SELF_ASSIGNMENT 6
#import <Foundation/Foundation.h>
@interface A : NSObject { int x; } - (void)setX:(int)x; - (int)x;
@end
@implementation A
- (void)setX:(int)x { x = x; }
- (int)x { return x; }
@end
int main() { @autoreleasepool { A *a = [A new]; [a setX:4]; printf("%d\n", [a x]); } return 0; }
