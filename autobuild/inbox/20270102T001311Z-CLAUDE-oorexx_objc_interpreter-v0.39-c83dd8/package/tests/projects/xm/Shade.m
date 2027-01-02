#import "Color.h"
@implementation Shade
#include "accessors.inc"
@end
#define WEIGHT 3
int weigh(void) { int total = 0; for (size_t i = 0; i < 4; i++)
#include "body.inc"
  static const unsigned all[] = {
#define X(n, v) v,
#include "colors.inc"
#undef X
  }; return total + (int)(sizeof all / sizeof *all); }
