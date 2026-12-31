#import <Foundation/Foundation.h>
#include <float.h>
#include <math.h>
@interface Vec3:NSObject{ @protected float v[3]; } +(instancetype)x:(float)x y:(float)y z:(float)z; -(Vec3*)cross:(Vec3*)o; -(float)dot:(Vec3*)o; @end
@implementation Vec3 +(instancetype)x:(float)x y:(float)y z:(float)z{ Vec3*r=[[self alloc] init]; r->v[0]=x; r->v[1]=y; r->v[2]=z; return r; } -(Vec3*)cross:(Vec3*)o{ return [Vec3 x:v[1]*o->v[2]-v[2]*o->v[1] y:v[2]*o->v[0]-v[0]*o->v[2] z:v[0]*o->v[1]-v[1]*o->v[0]]; } -(float)dot:(Vec3*)o{ float s=0; for(int i=0;i<3;i++) s+=v[i]*o->v[i]; return s; } -(NSString*)description{ return [NSString stringWithFormat:@"<%.2f,%.2f,%.2f>",v[0],v[1],v[2]]; } @end
int main(){ @autoreleasepool{ Vec3*a=[Vec3 x:1 y:2 z:3],*b=[Vec3 x:-1 y:0.5f z:0.1f]; printf("%s %.6f\n",[a cross:b].description.UTF8String,[a dot:b]); printf("%.8f %.8f\n",0.1f+0.2f,(float)0.1+(double)0.2); } return 0; }
