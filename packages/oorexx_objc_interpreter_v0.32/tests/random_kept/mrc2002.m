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
- (void)setHeld:(N *)h { if (h != held) { [held release]; held = [h retain]; } }
- (void)put:(N *)x { [bag addObject:x]; }
- (void)clear { [bag removeAllObjects]; }
- (void)dealloc { printf("-%d ", num); [held release]; [bag release]; [super dealloc]; }
@end
int main() {
  @autoreleasepool {
    N *v1 = [[N alloc] initNum:1];
    if (v1 != nil && [v1 num] > [v1 num]) [v1 put:v1];
    N *v2 = [[N alloc] initNum:2];
    [v2 release]; v2 = [[N alloc] initNum:3];
    [v1 release]; v1 = [[N alloc] initNum:4];
    {
      N *v3 = [[N alloc] initNum:5];
      if (v3 != nil && [v3 num] > [v3 num]) [v3 put:v3];
      @autoreleasepool {
        N *v4 = [[N alloc] initNum:6];
        printf("%d/%d ", [v1 num], [[v1 held] num]);
        [[v1 retain] autorelease];
        printf("%d/%d ", [v1 num], [[v1 held] num]);
        if (v1 != nil && [v1 num] > [v1 num]) [v1 put:v1];
        N *v5 = [[N alloc] initNum:7];
        [[v5 retain] autorelease];
        if (v1 != nil && [v3 num] > [v1 num]) [v3 put:v1];
        [v5 release];
        [v4 release];
      }
      printf("| ");
      N *v6 = [[N alloc] initNum:8];
      N *v7 = [[N alloc] initNum:9];
      [v7 release];
      [v6 release];
      [v3 release];
    }
    printf("| ");
    [v2 release];
    [v1 release];
  }
  printf("end\n"); return 0;
}
