#import <Foundation/Foundation.h>
@protocol Shape <NSObject>
@required - (double)area;
@optional - (NSString *)name;
@end
@interface Sq : NSObject <Shape> { double _w; } @end
@implementation Sq
- (instancetype)init { if((self=[super init])) { _w=2; } return self; }
- (double)area { return _w*_w; }
@end
int main(int argc, const char *argv[]) { @autoreleasepool {
id<Shape> s=[Sq new]; printf("%.1f\n",[s area]); if([s respondsToSelector:@selector(name)]) printf("%s\n",[[s name] UTF8String]); NSArray<id<Shape>> *l=@[s,[Sq new]]; double t=0; for(id<Shape> x in l) t+=[x area]; printf("%.1f\n",t); printf("%s\n",[NSStringFromProtocol(@protocol(Shape)) UTF8String]);
} return 0; }
