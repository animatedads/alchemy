#import "Circle.h"
#import "Shape_Private.h"
@implementation Circle { double _r; }
- (instancetype)initWithRadius:(double)r { if (self = [super initWithTag:@"circle"]) _r = r; return self; }
- (double)area { return kPi * SQ(_r); }
@end
