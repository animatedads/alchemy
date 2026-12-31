#import "Rect.h"
#import "Shape_Private.h"
@interface Rect () { Dim _d; }
@end
@implementation Rect
- (instancetype)initWithSize:(Dim)d { if (self = [super initWithTag:@"rect"]) _d = d; return self; }
- (double)area { return _d.w * _d.h; }
@end
