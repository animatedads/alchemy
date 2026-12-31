#import <Foundation/Foundation.h>
@protocol Shape<NSObject> @property(readonly) double area; @optional -(NSString*)nick; +(NSString*)kind; @end
@interface Sq:NSObject<Shape>{ double s; } +(instancetype)side:(double)x; @end
@implementation Sq +(instancetype)side:(double)x{ Sq*q=[self new]; q->s=x; return q; } -(double)area{ return s*s; } +(NSString*)kind{ return @"square"; } @end
@interface Ci:NSObject<Shape> @property double r; @end @implementation Ci -(double)area{ return M_PI*_r*_r; } -(NSString*)nick{ return @"round"; } @end
int main(){ @autoreleasepool{ Ci*c=[Ci new]; c.r=1.5; NSArray<id<Shape>>*a=@[[Sq side:2],c]; for(id<Shape> s in a) printf("%.3f %s %s\n",s.area,[s respondsToSelector:@selector(nick)]?[s nick].UTF8String:"none",[[s class] respondsToSelector:@selector(kind)]?[[[s class] kind] UTF8String]:"?"); printf("%d\n",[Sq conformsToProtocol:@protocol(Shape)]); } return 0; }
