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
    N *v2 = [[N alloc] initNum:2];
    if (v2 != nil && [v1 num] > [v2 num]) [v1 put:v2];
    int (^b3)(void) = ^{ return [v1 num]; };
    printf("b%d ", b3());
    int (^b4)(void) = ^{ return [v2 num]; };
    printf("b%d ", b4());
    v2 = v2;
    v2 = [[N alloc] initNum:4];
    N *v5 = [[N alloc] initNum:5];
    __weak N *w6 = v1;
  }
  printf("end\n"); return 0;
}
