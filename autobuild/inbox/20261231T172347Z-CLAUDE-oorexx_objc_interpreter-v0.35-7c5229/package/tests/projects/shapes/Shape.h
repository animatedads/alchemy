#import <Foundation/Foundation.h>
#import "Geometry.h"
typedef NS_OPTIONS(NSUInteger, ShapeStyle) { ShapeStyleNone = 0, ShapeStyleFill = 1 << 0, ShapeStyleStroke = 1 << 1 };
NS_ASSUME_NONNULL_BEGIN
@interface Shape : NSObject
@property (nonatomic) ShapeStyle style;
@property (nonatomic, readonly) double area;
@property (class, nonatomic, readonly) NSUInteger alive;
+ (nullable instancetype)shapeFromString:(NSString *)s;
- (NSComparisonResult)compare:(Shape *)other;
@end
NS_ASSUME_NONNULL_END
