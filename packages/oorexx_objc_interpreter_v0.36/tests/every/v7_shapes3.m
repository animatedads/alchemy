#import <Foundation/Foundation.h>
#import <dispatch/dispatch.h>
@interface Shape:NSObject +(instancetype)shapeWithSpec:(NSDictionary*)d; @property(nonatomic,readonly) CGFloat area; @end @interface Rect:Shape{ CGRect r; } @end @interface Circ:Shape{ CGFloat rad; } @end
@implementation Shape +(instancetype)shapeWithSpec:(NSDictionary*)d{ Class c=NSClassFromString(d[@"type"]); if(![c isSubclassOfClass:self]) return nil; Shape*s=[[c alloc] init]; for(NSString*k in d) if(![k isEqual:@"type"]) [s setValue:d[k] forKey:k]; return s; } -(CGFloat)area{ return 0; } @end
@implementation Rect -(CGFloat)area{ return r.size.width*r.size.height; } @end @implementation Circ -(CGFloat)area{ return 3*rad*rad; } @end
int main(){ @autoreleasepool{ NSArray*a=@[@{@"type":@"Circ",@"rad":@2},@{@"type":@"Rect",@"r":[NSValue valueWithRect:NSMakeRect(1,2,3,4)]},@{@"type":@"NSString"}]; for(NSDictionary*d in a){ Shape*s=[Shape shapeWithSpec:d]; printf("%s %.1f\n",s?NSStringFromClass([s class]).UTF8String:"nil",s.area); } } return 0; }
