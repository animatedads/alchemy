#import <Foundation/Foundation.h>
#import <dispatch/dispatch.h>
#include <math.h>
#define FOREACH(X) X(red) X(green) X(blue)
#define AS_ENUM(n) C_##n,
#define AS_NAME(n) @#n,
#define SWAP(a,b) do{ __typeof__(a) _t=a; a=b; b=_t; }while(0)
#define MAX3(a,b,c) MAX(MAX(a,b),c)
#define CLAMP(x,lo,hi) ({ __auto_type _x=(x); _x<(lo)?(lo):_x>(hi)?(hi):_x; })
#define strongify(v) __strong __typeof__(v##_w) v=v##_w
enum{ FOREACH(AS_ENUM) C_n }; 
int main(){ @autoreleasepool{ NSArray*n=@[FOREACH(AS_NAME)]; printf("%d %s %d\n",C_blue,[n[C_green] UTF8String],C_n); double a=1.5,b=2.5; SWAP(a,b); NSString*s=@"s",*t=@"t"; SWAP(s,t); printf("%g %g %s\n",a,b,s.UTF8String); printf("%d %d %g\n",MAX3(1,9,4),CLAMP(15,0,10),CLAMP(-0.5,0.0,1.0)); NSObject*o=[NSObject new]; __weak NSObject*o_w=o; void(^f)(void)=^{ strongify(o); printf("%d\n",o!=nil); }; f(); o=nil; f(); int arr[5]={[1]=7,[3]=9,4}; printf("%d%d%d%d%d\n",arr[0],arr[1],arr[2],arr[3],arr[4]); } return 0; }
