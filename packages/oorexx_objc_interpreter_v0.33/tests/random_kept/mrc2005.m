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
    if (v2 != nil && [v1 num] > [v2 num]) [v1 put:v2];
    {
      [v2 release]; v2 = [[N alloc] initNum:3];
      if (v2 != nil && [v2 num] > [v2 num]) [v2 put:v2];
      printf("%d/%d ", [v1 num], [[v1 held] num]);
      @autoreleasepool {
        printf("%d/%d ", [v1 num], [[v1 held] num]);
        [[v1 retain] autorelease];
        printf("%d/%d ", [v2 num], [[v2 held] num]);
        N *v3 = [[N alloc] initNum:4];
        if (v1 != nil && [v3 num] > [v1 num]) [v3 put:v1];
        [v3 release];
      }
      printf("| ");
      [v2 setHeld:nil];
      if ([v1 num] > [v1 num]) [v1 setHeld:v1];
      N *v4 = [[N alloc] initNum:5];
      [v4 release];
    }
    printf("| ");
    [v2 clear];
    if (v1 != nil && [v1 num] > [v1 num]) [v1 put:v1];
    N *v5 = [[N alloc] initNum:6];
    if ([v2 num] > [v1 num]) [v2 setHeld:v1];
    {
      N *v6 = [[N alloc] initNum:7];
      printf("%d/%d ", [v5 num], [[v5 held] num]);
      printf("%d/%d ", [v6 num], [[v6 held] num]);
      @autoreleasepool {
        [[v1 retain] autorelease];
        if (v2 != nil && [v5 num] > [v2 num]) [v5 put:v2];
        [v6 setHeld:nil];
        [v1 release]; v1 = [[N alloc] initNum:8];
        if (v6 != nil && [v6 num] > [v6 num]) [v6 put:v6];
        [v1 release]; v1 = [[N alloc] initNum:9];
        N *v7 = [[N alloc] initNum:10];
        [[v6 retain] autorelease];
        [v7 release];
      }
      printf("| ");
      [v1 release]; v1 = [[N alloc] initNum:11];
      {
        if ([v1 num] > [v1 num]) [v1 setHeld:v1];
        [v1 release]; v1 = [[N alloc] initNum:12];
        printf("%d/%d ", [v6 num], [[v6 held] num]);
        if (v6 != nil && [v2 num] > [v6 num]) [v2 put:v6];
        if (v2 != nil && [v6 num] > [v2 num]) [v6 put:v2];
        [v5 release]; v5 = [[N alloc] initNum:13];
      }
      printf("| ");
      if ([v5 num] > [v5 num]) [v5 setHeld:v5];
      [v6 release];
    }
    printf("| ");
    [v5 release];
    [v2 release];
    [v1 release];
  }
  printf("end\n"); return 0;
}
