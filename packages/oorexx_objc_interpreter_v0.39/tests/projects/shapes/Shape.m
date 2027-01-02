#import "Shape_Private.h"
#import "Circle.h"
#import "Rect.h"
static NSUInteger alive;
@implementation Shape
+ (NSUInteger)alive { return alive; }
- (instancetype)initWithTag:(NSString *)tag { if (self = [super init]) { _tag = tag; alive++; } return self; }
- (void)dealloc { alive--; }
+ (instancetype)shapeFromString:(NSString *)s {
  NSArray *p = [s componentsSeparatedByString:@" "];
  if ([p[0] isEqualToString:@"circle"] && p.count == 2) return [[Circle alloc] initWithRadius:[p[1] doubleValue]];
  if ([p[0] isEqualToString:@"rect"] && p.count == 3) return [[Rect alloc] initWithSize:DimMake([p[1] doubleValue], [p[2] doubleValue])];
  return nil;
}
- (double)area { return 0; }
- (NSComparisonResult)compare:(Shape *)o { return self.area < o.area ? NSOrderedAscending : self.area > o.area ? NSOrderedDescending : NSOrderedSame; }
- (NSString *)description { return [NSString stringWithFormat:@"%@(%.2f)%@", self.tag, self.area, self.style & ShapeStyleFill ? @"*" : @""]; }
@end
