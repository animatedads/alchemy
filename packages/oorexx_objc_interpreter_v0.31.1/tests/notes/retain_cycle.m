// expect RETAIN_CYCLE 9
#import <Foundation/Foundation.h>
@interface V : NSObject
@property (copy) void (^done)(void); @property int n;
@end
@implementation V
@end
int main() { @autoreleasepool {
  V *v = [V new];
  v.done = ^{ v.n++; };
  v.done(); } return 0; }
