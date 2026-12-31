#import <Foundation/Foundation.h>
#import <dispatch/dispatch.h>
#import <objc/runtime.h>
#include <string.h>
#include <math.h>
@protocol Sh<NSObject> @property(readonly) double area; @end @interface C:NSObject<Sh,NSCopying,NSCoding> @property double r; @end @implementation C -(double)area{ return M_PI*_r*_r; } -(id)copyWithZone:(NSZone*)z{ C*c=[[self.class allocWithZone:z] init]; c.r=_r; return c; } -(void)encodeWithCoder:(NSCoder*)k{ [k encodeDouble:_r forKey:@"r"]; } -(id)initWithCoder:(NSCoder*)k{ if((self=[super init])) _r=[k decodeDoubleForKey:@"r"]; return self; } -(BOOL)isEqual:(id)o{ return self==o||([o isKindOfClass:C.class]&&[(C*)o r]==_r); } -(NSUInteger)hash{ return @(_r).hash; } @end
int main(){ @autoreleasepool{ C*a=[C new]; a.r=2; C*b=[a copy]; NSData*d=[NSKeyedArchiver archivedDataWithRootObject:a]; C*e=[NSKeyedUnarchiver unarchiveObjectWithData:d]; printf("%d %d %.3f %d\n",[a isEqual:b],[a isEqual:e],e.area,a==b); NSMutableSet*s=[NSMutableSet setWithObjects:a,b,nil]; b.r=3; printf("%lu %d\n",(unsigned long)s.count,[a conformsToProtocol:@protocol(Sh)]); id<Sh> x=b; printf("%.2f %s\n",x.area,NSStringFromSelector(@selector(area)).UTF8String); unsigned n; objc_property_t*p=class_copyPropertyList(C.class,&n); for(unsigned i=0;i<n;i++) printf("%s;",property_getName(p[i])); free(p); puts(""); } return 0; }
