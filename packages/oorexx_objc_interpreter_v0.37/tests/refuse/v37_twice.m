// expect DUPLICATE 9 arc
#import <Foundation/Foundation.h>
@interface A : NSObject
- (int) x;
@end
@implementation A
- (int) x { return 1; }

- (int) x { return 2; }
@end
int main(void) { printf("%d\n", [[A new] x]); return 0; }
