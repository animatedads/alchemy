#import "Color.h"
@implementation Color { unsigned _v; } - (unsigned)rgb { return _v; }
#define X(n, v) + (Color *)n { static Color *c; static dispatch_once_t once; dispatch_once(&once, ^{ c = [Color new]; c->_v = v; }); return c; }
#include "colors.inc"
#undef X
#include "accessors.inc"
@end
NSString *ColorTitle(ColorName n) { switch (n) {
#define X(n, v) case ColorName##n: return @#n;
#include "colors.inc"
#undef X
  case ColorNameCount: break; } return nil; }
