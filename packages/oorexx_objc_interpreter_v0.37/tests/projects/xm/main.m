#import "Color.h"
#import <dispatch/dispatch.h>
#define WEIGHT 10
int main(void) { @autoreleasepool { int total = 0; for (int i = 0; i < 3; i++)
#include "body.inc"
  printf("%d %d %lu\n", total, weigh(), (unsigned long)ColorNameCount);
  NSArray *all = @[
#define X(n, v) [Color n],
#include "colors.inc"
#undef X
  ]; for (Color *c in all) printf("%06x %s %s\n", c.rgb, ColorTitle([all indexOfObject:c]).UTF8String, [[c twice] UTF8String]); printf("%s %d\n", [[Shade new] kind].UTF8String, [Color Red] == [Color Red]); } return 0; }
