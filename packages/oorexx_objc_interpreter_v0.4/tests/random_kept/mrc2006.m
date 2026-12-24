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
    [v1 clear];
    N *v2 = [[N alloc] initNum:3];
    N *v3 = [[N alloc] initNum:4];
    [v3 release]; v3 = [[N alloc] initNum:5];
    {
      [v3 release]; v3 = [[N alloc] initNum:6];
      printf("%d/%d ", [v1 num], [[v1 held] num]);
      if (v2 != nil && [v3 num] > [v2 num]) [v3 put:v2];
      N *v4 = [[N alloc] initNum:7];
      {
        [v2 setHeld:nil];
        [v1 setHeld:nil];
        printf("%d/%d ", [v2 num], [[v2 held] num]);
        [v3 release]; v3 = [[N alloc] initNum:8];
        [v4 setHeld:nil];
        if (v3 != nil && [v3 num] > [v3 num]) [v3 put:v3];
        if ([v2 num] > [v3 num]) [v2 setHeld:v3];
      }
      printf("| ");
      [v2 setHeld:nil];
      printf("%d/%d ", [v2 num], [[v2 held] num]);
      if ([v1 num] > [v2 num]) [v1 setHeld:v2];
      {
        if (v1 != nil && [v4 num] > [v1 num]) [v4 put:v1];
        if (v1 != nil && [v4 num] > [v1 num]) [v4 put:v1];
        [v3 release]; v3 = [[N alloc] initNum:9];
        [v2 clear];
        N *v5 = [[N alloc] initNum:10];
        [v5 release]; v5 = [[N alloc] initNum:11];
        if (v2 != nil && [v4 num] > [v2 num]) [v4 put:v2];
        [v5 release];
      }
      printf("| ");
      [v4 release];
    }
    printf("| ");
    @autoreleasepool {
      [v2 release]; v2 = [[N alloc] initNum:12];
      if (v3 != nil && [v1 num] > [v3 num]) [v1 put:v3];
      [v3 setHeld:nil];
      {
        [[v3 retain] autorelease];
        [v1 release]; v1 = [[N alloc] initNum:13];
        printf("%d/%d ", [v3 num], [[v3 held] num]);
        printf("%d/%d ", [v3 num], [[v3 held] num]);
        if (v2 != nil && [v2 num] > [v2 num]) [v2 put:v2];
      }
      printf("| ");
      if ([v3 num] > [v3 num]) [v3 setHeld:v3];
      if (v3 != nil && [v1 num] > [v3 num]) [v1 put:v3];
      @autoreleasepool {
        N *v6 = [[N alloc] initNum:14];
        if (v3 != nil && [v6 num] > [v3 num]) [v6 put:v3];
        [v3 clear];
        N *v7 = [[N alloc] initNum:15];
        N *v8 = [[N alloc] initNum:16];
        N *v9 = [[N alloc] initNum:17];
        if (v8 != nil && [v9 num] > [v8 num]) [v9 put:v8];
        N *v10 = [[N alloc] initNum:18];
        [v10 release];
        [v9 release];
        [v8 release];
        [v7 release];
        [v6 release];
      }
      printf("| ");
      if (v1 != nil && [v3 num] > [v1 num]) [v3 put:v1];
    }
    printf("| ");
    if (v1 != nil && [v2 num] > [v1 num]) [v2 put:v1];
    [v3 release];
    [v2 release];
    [v1 release];
  }
  printf("end\n"); return 0;
}
