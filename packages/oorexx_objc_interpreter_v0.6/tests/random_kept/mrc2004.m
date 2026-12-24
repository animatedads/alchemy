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
    @autoreleasepool {
      if ([v1 num] > [v1 num]) [v1 setHeld:v1];
      @autoreleasepool {
        N *v2 = [[N alloc] initNum:3];
        N *v3 = [[N alloc] initNum:4];
        [[v2 retain] autorelease];
        [v3 setHeld:nil];
        N *v4 = [[N alloc] initNum:5];
        [v4 release]; v4 = [[N alloc] initNum:6];
        if ([v2 num] > [v3 num]) [v2 setHeld:v3];
        if ([v3 num] > [v3 num]) [v3 setHeld:v3];
        [v4 release];
        [v3 release];
        [v2 release];
      }
      printf("| ");
      if (v1 != nil && [v1 num] > [v1 num]) [v1 put:v1];
      {
        N *v5 = [[N alloc] initNum:7];
        N *v6 = [[N alloc] initNum:8];
        [[v6 retain] autorelease];
        if ([v6 num] > [v1 num]) [v6 setHeld:v1];
        [v1 release]; v1 = [[N alloc] initNum:9];
        printf("%d/%d ", [v5 num], [[v5 held] num]);
        N *v7 = [[N alloc] initNum:10];
        if (v7 != nil && [v5 num] > [v7 num]) [v5 put:v7];
        [v7 release];
        [v6 release];
        [v5 release];
      }
      printf("| ");
      @autoreleasepool {
        N *v8 = [[N alloc] initNum:11];
        [[v8 retain] autorelease];
        printf("%d/%d ", [v1 num], [[v1 held] num]);
        N *v9 = [[N alloc] initNum:12];
        [[v9 retain] autorelease];
        [v9 release];
        [v8 release];
      }
      printf("| ");
    }
    printf("| ");
    {
      N *v10 = [[N alloc] initNum:13];
      @autoreleasepool {
        printf("%d/%d ", [v10 num], [[v10 held] num]);
        [v1 setHeld:nil];
        [[v1 retain] autorelease];
        [[v1 retain] autorelease];
        printf("%d/%d ", [v1 num], [[v1 held] num]);
        [v1 release]; v1 = [[N alloc] initNum:14];
        printf("%d/%d ", [v10 num], [[v10 held] num]);
      }
      printf("| ");
      printf("%d/%d ", [v1 num], [[v1 held] num]);
      N *v11 = [[N alloc] initNum:15];
      @autoreleasepool {
        [v10 clear];
        [[v10 retain] autorelease];
        [v11 release]; v11 = [[N alloc] initNum:16];
        if ([v10 num] > [v11 num]) [v10 setHeld:v11];
        printf("%d/%d ", [v10 num], [[v10 held] num]);
        [v11 setHeld:nil];
        N *v12 = [[N alloc] initNum:17];
        [[v1 retain] autorelease];
        N *v13 = [[N alloc] initNum:18];
        [v13 release];
        [v12 release];
      }
      printf("| ");
      if ([v11 num] > [v10 num]) [v11 setHeld:v10];
      N *v14 = [[N alloc] initNum:19];
      N *v15 = [[N alloc] initNum:20];
      [v15 release];
      [v14 release];
      [v11 release];
      [v10 release];
    }
    printf("| ");
    if (v1 != nil && [v1 num] > [v1 num]) [v1 put:v1];
    if ([v1 num] > [v1 num]) [v1 setHeld:v1];
    [v1 release];
  }
  printf("end\n"); return 0;
}
