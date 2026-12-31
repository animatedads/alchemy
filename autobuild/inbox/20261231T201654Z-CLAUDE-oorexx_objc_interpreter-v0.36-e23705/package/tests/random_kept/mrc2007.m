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
    N *v2 = [[N alloc] initNum:2];
    if ([v2 num] > [v1 num]) [v2 setHeld:v1];
    {
      {
        [v1 release]; v1 = [[N alloc] initNum:3];
        [[v2 retain] autorelease];
        N *v3 = [[N alloc] initNum:4];
        [v2 release]; v2 = [[N alloc] initNum:5];
        [[v2 retain] autorelease];
        [v3 release];
      }
      printf("| ");
      printf("%d/%d ", [v1 num], [[v1 held] num]);
      [v2 setHeld:nil];
      if ([v1 num] > [v1 num]) [v1 setHeld:v1];
      [v2 release]; v2 = [[N alloc] initNum:6];
      N *v4 = [[N alloc] initNum:7];
      if ([v1 num] > [v4 num]) [v1 setHeld:v4];
      [v4 release];
    }
    printf("| ");
    if ([v2 num] > [v1 num]) [v2 setHeld:v1];
    if ([v2 num] > [v1 num]) [v2 setHeld:v1];
    [v2 release]; v2 = [[N alloc] initNum:8];
    [v2 release];
    [v1 release];
  }
  printf("end\n"); return 0;
}
