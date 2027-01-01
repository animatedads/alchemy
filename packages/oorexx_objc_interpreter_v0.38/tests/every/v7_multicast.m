#import <Foundation/Foundation.h>
@interface Multi:NSObject{ NSMutableArray*l; } -(void)add:(id)o; @end
@implementation Multi -(void)add:(id)o{ if(!l) l=[NSMutableArray array]; [l addObject:o]; } -(BOOL)respondsToSelector:(SEL)s{ for(id o in l) if([o respondsToSelector:s]) return YES; return [super respondsToSelector:s]; }
-(NSMethodSignature*)methodSignatureForSelector:(SEL)s{ NSMethodSignature*g=[super methodSignatureForSelector:s]; if(g) return g; for(id o in l) if((g=[o methodSignatureForSelector:s])) return g; return nil; }
-(void)forwardInvocation:(NSInvocation*)i{ for(id o in l) if([o respondsToSelector:i.selector]) [i invokeWithTarget:o]; } @end
@interface L1:NSObject @end @implementation L1 -(void)tick:(int)n name:(NSString*)s{ printf("1:%d %s\n",n,s.UTF8String); } @end
@interface L2:NSObject @end @implementation L2 -(void)tick:(int)n name:(NSString*)s{ printf("2:%d %s\n",n,s.UTF8String); } -(double)half:(double)x{ return x/2; } @end
int main(){ @autoreleasepool{ Multi*m=[Multi new]; [m add:[L1 new]]; [m add:[L2 new]]; [(L1*)m tick:3 name:@"x"]; printf("%.2f %d\n",[(L2*)m half:5],[m respondsToSelector:@selector(half:)]); } return 0; }
