// expect RETAIN_CYCLE 8
#import <Foundation/Foundation.h>
@interface V : NSObject { int _n; void (^_b)(void); } 
- (void)arm; @end
@implementation V
- (void)arm { _b = ^{ _n++; }; }
@end
int main() { @autoreleasepool { V *v = [V new]; [v arm]; } return 0; }
