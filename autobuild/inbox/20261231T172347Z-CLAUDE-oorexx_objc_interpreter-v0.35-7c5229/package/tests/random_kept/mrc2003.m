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
    [v1 release]; v1 = [[N alloc] initNum:2];
    if ([v1 num] > [v1 num]) [v1 setHeld:v1];
    N *v2 = [[N alloc] initNum:3];
    N *v3 = [[N alloc] initNum:4];
    N *v4 = [[N alloc] initNum:5];
    {
      if (v1 != nil && [v4 num] > [v1 num]) [v4 put:v1];
      printf("%d/%d ", [v3 num], [[v3 held] num]);
      if ([v1 num] > [v2 num]) [v1 setHeld:v2];
      if ([v1 num] > [v4 num]) [v1 setHeld:v4];
      printf("%d/%d ", [v4 num], [[v4 held] num]);
      if ([v2 num] > [v3 num]) [v2 setHeld:v3];
      if ([v3 num] > [v3 num]) [v3 setHeld:v3];
      @autoreleasepool {
        printf("%d/%d ", [v1 num], [[v1 held] num]);
        [[v2 retain] autorelease];
        N *v5 = [[N alloc] initNum:6];
        printf("%d/%d ", [v3 num], [[v3 held] num]);
        N *v6 = [[N alloc] initNum:7];
        [[v2 retain] autorelease];
        N *v7 = [[N alloc] initNum:8];
        if ([v3 num] > [v6 num]) [v3 setHeld:v6];
        if ([v2 num] > [v3 num]) [v2 setHeld:v3];
        [v7 release];
        [v6 release];
        [v5 release];
      }
      printf("| ");
      printf("%d/%d ", [v2 num], [[v2 held] num]);
    }
    printf("| ");
    [v4 release];
    [v3 release];
    [v2 release];
    [v1 release];
  }
  printf("end\n"); return 0;
}
