// expect NOTHING
#import <Foundation/Foundation.h>
#import <objc/runtime.h>
@interface T:NSObject -(NSString*)mk; -(int)two:(int)x; @end @implementation T -(NSString*)mk{ return [NSString stringWithFormat:@"%d",4]; } -(int)two:(int)x{ return 2*x; } @end
int main(){ @autoreleasepool{ T*t=[T new]; NSInvocation*i=[NSInvocation invocationWithMethodSignature:[t methodSignatureForSelector:@selector(mk)]]; i.selector=@selector(mk); [i invokeWithTarget:t]; __unsafe_unretained NSString*s; [i getReturnValue:&s]; puts(s.UTF8String); void*p; [i getReturnValue:&p]; puts([(__bridge NSString*)p UTF8String]); } return 0; }
