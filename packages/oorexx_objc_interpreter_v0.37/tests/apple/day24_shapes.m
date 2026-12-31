// -fno-objc-arc
#import <Foundation/Foundation.h>
#include <math.h>
/* shapes with an abstract base class, a visitor through categories, archiving the old way, comparison functions, C arrays of objects */
@interface Shape : NSObject <NSCoding, NSCopying> { NSPoint origin; NSString *name; } + (Shape *)shapeWithDictionary:(NSDictionary *)d; - (id)initWithOrigin:(NSPoint)p name:(NSString *)n; - (double)area; - (NSRect)bounds; - (NSString *)name; - (NSComparisonResult)compareArea:(Shape *)o; @end
@interface Circle : Shape { float radius; } - (id)initWithRadius:(float)r origin:(NSPoint)p; @end
@interface Polygon : Shape { NSPoint *points; unsigned count; } - (id)initWithPoints:(const NSPoint *)p count:(unsigned)n; @end
@implementation Shape
+ (Shape *)shapeWithDictionary:(NSDictionary *)d { NSString *k = [d objectForKey:@"kind"]; if ([k isEqualToString:@"circle"]) return [[[Circle alloc] initWithRadius:[[d objectForKey:@"r"] floatValue] origin:NSPointFromString([d objectForKey:@"at"])] autorelease]; if ([k isEqualToString:@"polygon"]) { NSArray *a = [d objectForKey:@"points"]; NSPoint *p = NSZoneMalloc(NULL, [a count] * sizeof(NSPoint)); unsigned i; for (i = 0; i < [a count]; i++) p[i] = NSPointFromString([a objectAtIndex:i]); Shape *s = [[[Polygon alloc] initWithPoints:p count:i] autorelease]; NSZoneFree(NULL, p); return s; } [NSException raise:NSInvalidArgumentException format:@"unknown kind %@", k]; return nil; }
- (id)initWithOrigin:(NSPoint)p name:(NSString *)n { if (self = [super init]) { origin = p; name = [n retain]; } return self; }
- (void)dealloc { [name release]; [super dealloc]; }
- (double)area { [self doesNotRecognizeSelector:_cmd]; return 0; } - (NSRect)bounds { return NSMakeRect(origin.x, origin.y, 0, 0); } - (NSString *)name { return name; }
- (NSComparisonResult)compareArea:(Shape *)o { double a = [self area], b = [o area]; return a < b ? NSOrderedAscending : a > b ? NSOrderedDescending : NSOrderedSame; }
- (void)encodeWithCoder:(NSCoder *)c { [c encodeObject:name forKey:@"name"]; [c encodeDouble:origin.x forKey:@"x"]; [c encodeDouble:origin.y forKey:@"y"]; } - (id)initWithCoder:(NSCoder *)c { return [self initWithOrigin:NSMakePoint([c decodeDoubleForKey:@"x"], [c decodeDoubleForKey:@"y"]) name:[c decodeObjectForKey:@"name"]]; }
- (id)copyWithZone:(NSZone *)z { return [self retain]; } - (NSString *)description { NSRect b = [self bounds]; return [NSString stringWithFormat:@"%@ %.2f (%g %g %g %g)", name, [self area], b.origin.x, b.origin.y, b.size.width, b.size.height]; }
@end
@implementation Circle
- (id)initWithRadius:(float)r origin:(NSPoint)p { self = [super initWithOrigin:p name:@"circle"]; if (self) radius = r; return self; } - (double)area { return M_PI * radius * radius; } - (NSRect)bounds { return NSInsetRect(NSMakeRect(origin.x, origin.y, 0, 0), -radius, -radius); }
- (void)encodeWithCoder:(NSCoder *)c { [super encodeWithCoder:c]; [c encodeFloat:radius forKey:@"r"]; } - (id)initWithCoder:(NSCoder *)c { if (self = [super initWithCoder:c]) radius = [c decodeFloatForKey:@"r"]; return self; }
@end
@implementation Polygon
- (id)initWithPoints:(const NSPoint *)p count:(unsigned)n { NSAssert(n > 2, @"a polygon needs three points"); if (self = [super initWithOrigin:p[0] name:[NSString stringWithFormat:@"%u-gon", n]]) { points = malloc(n * sizeof *points); memcpy(points, p, n * sizeof *points); count = n; } return self; }
- (void)dealloc { free(points); [super dealloc]; }
- (double)area { double s = 0; unsigned i; for (i = 0; i < count; i++) { NSPoint a = points[i], b = points[(i + 1) % count]; s += a.x * b.y - b.x * a.y; } return fabs(s) / 2; }
- (NSRect)bounds { double x0 = INFINITY, y0 = INFINITY, x1 = -INFINITY, y1 = -INFINITY; unsigned i; for (i = 0; i < count; i++) { x0 = fmin(x0, points[i].x); y0 = fmin(y0, points[i].y); x1 = fmax(x1, points[i].x); y1 = fmax(y1, points[i].y); } return NSMakeRect(x0, y0, x1 - x0, y1 - y0); }
- (void)encodeWithCoder:(NSCoder *)c { [super encodeWithCoder:c]; NSMutableArray *a = [NSMutableArray array]; unsigned i; for (i = 0; i < count; i++) [a addObject:[NSValue valueWithPoint:points[i]]]; [c encodeObject:a forKey:@"p"]; }
- (id)initWithCoder:(NSCoder *)c { NSArray *a = [c decodeObjectForKey:@"p"]; if (self = [super initWithCoder:c]) { count = [a count]; points = malloc(count * sizeof *points); unsigned i = 0; NSEnumerator *e = [a objectEnumerator]; NSValue *v; while (v = [e nextObject]) points[i++] = [v pointValue]; } return self; }
@end
int main(int argc, char *argv[]) { NSAutoreleasePool *pool = [NSAutoreleasePool new]; NSString *plist = @"( { kind = circle; r = 2.5; at = \"{1, 1}\"; }, { kind = polygon; points = (\"{0, 0}\", \"{4, 0}\", \"{4, 3}\"); }, { kind = polygon; points = (\"{0,0}\", \"{2,0}\", \"{2,2}\", \"{0,2}\"); } )";
  NSArray *a = [plist propertyList]; NSMutableArray *s = [NSMutableArray arrayWithCapacity:[a count]]; NSEnumerator *e = [a objectEnumerator]; id d; while ((d = [e nextObject])) [s addObject:[Shape shapeWithDictionary:d]]; [s sortUsingSelector:@selector(compareArea:)]; e = [s objectEnumerator]; while ((d = [e nextObject])) printf("%s\n", [[d description] UTF8String]);
  NSData *z = [NSKeyedArchiver archivedDataWithRootObject:s]; NSArray *b = [NSKeyedUnarchiver unarchiveObjectWithData:z]; printf("%d\n", [[b description] isEqualToString:[s description]]); Shape *all[3]; [s getObjects:all]; double t = 0; int i; for (i = 0; i < 3; i++) t += [all[i] area]; printf("%.3f\n", t);
  NSMutableDictionary *by = [NSMutableDictionary dictionary]; [by setObject:@"big" forKey:[s lastObject]]; printf("%s\n", [[by objectForKey:[s lastObject]] UTF8String]); NS_DURING [Shape shapeWithDictionary:[NSDictionary dictionaryWithObject:@"blob" forKey:@"kind"]]; NS_HANDLER printf("%s: %s\n", [[localException name] UTF8String], [[localException reason] UTF8String]); NS_ENDHANDLER
  NS_DURING [[[Shape alloc] init] area]; NS_HANDLER printf("%s\n", [[localException name] UTF8String]); NS_ENDHANDLER [pool release]; return 0; }
