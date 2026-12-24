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
    if ([v1 num] > [v1 num]) [v1 setHeld:v1];
    @autoreleasepool {
      printf("%d/%d ", [v1 num], [[v1 held] num]);
      {
        if ([v1 num] > [v1 num]) [v1 setHeld:v1];
        if ([v1 num] > [v1 num]) [v1 setHeld:v1];
        N *v2 = [[N alloc] initNum:2];
        [[v2 retain] autorelease];
        if ([v2 num] > [v2 num]) [v2 setHeld:v2];
        N *v3 = [[N alloc] initNum:3];
        printf("%d/%d ", [v1 num], [[v1 held] num]);
        N *v4 = [[N alloc] initNum:4];
        [v4 release];
        [v3 release];
        [v2 release];
      }
      printf("| ");
      {
        N *v5 = [[N alloc] initNum:5];
        if (v5 != nil && [v5 num] > [v5 num]) [v5 put:v5];
        [[v1 retain] autorelease];
        [[v1 retain] autorelease];
        if (v1 != nil && [v5 num] > [v1 num]) [v5 put:v1];
        N *v6 = [[N alloc] initNum:6];
        if ([v1 num] > [v6 num]) [v1 setHeld:v6];
        [[v1 retain] autorelease];
        N *v7 = [[N alloc] initNum:7];
        [v7 release];
        [v6 release];
        [v5 release];
      }
      printf("| ");
      N *v8 = [[N alloc] initNum:8];
      {
        [[v1 retain] autorelease];
        [v8 setHeld:nil];
        N *v9 = [[N alloc] initNum:9];
        if (v9 != nil && [v1 num] > [v9 num]) [v1 put:v9];
        if (v9 != nil && [v8 num] > [v9 num]) [v8 put:v9];
        N *v10 = [[N alloc] initNum:10];
        [v8 release]; v8 = [[N alloc] initNum:11];
        [v10 release];
        [v9 release];
      }
      printf("| ");
      if (v8 != nil && [v8 num] > [v8 num]) [v8 put:v8];
      [v8 clear];
      if ([v1 num] > [v8 num]) [v1 setHeld:v8];
      [v8 setHeld:nil];
      [v8 release];
    }
    printf("| ");
    N *v11 = [[N alloc] initNum:12];
    N *v12 = [[N alloc] initNum:13];
    N *v13 = [[N alloc] initNum:14];
    [v13 release];
    [v12 release];
    [v11 release];
    [v1 release];
  }
  printf("end\n"); return 0;
}
