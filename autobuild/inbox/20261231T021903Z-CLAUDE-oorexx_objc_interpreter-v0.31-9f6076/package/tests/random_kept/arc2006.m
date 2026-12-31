#import <Foundation/Foundation.h>
@interface N : NSObject {
  int num; N *held; NSMutableArray *bag;
}
- (id)initNum:(int)n;
- (int)num;
- (N *)held;
- (void)setHeld:(N *)h;
- (void)put:(N *)x;
- (void)clear;
@end
@implementation N
- (id)initNum:(int)n { self = [super init]; num = n; bag = [[NSMutableArray alloc] init]; return self; }
- (int)num { return num; }
- (N *)held { return held; }
- (void)setHeld:(N *)h { held = h; }
- (void)put:(N *)x { [bag addObject:x]; }
- (void)clear { [bag removeAllObjects]; }
- (void)dealloc { printf("-%d ", num); }
@end
int main() {
  @autoreleasepool {
    N *v1 = [[N alloc] initNum:1];
    v1 = [[N alloc] initNum:2];
    if (v1 != nil && [v1 num] > [v1 num]) [v1 put:v1];
    int (^b2)(void) = ^{ return [v1 num]; };
    printf("b%d ", b2());
    if (v1 != nil && [v1 num] > [v1 num]) [v1 put:v1];
    N *v3 = [[N alloc] initNum:3];
    N *v4 = [[N alloc] initNum:4];
    v1 = v4;
    __weak N *w5 = v3;
  }
  printf("end\n"); return 0;
}
