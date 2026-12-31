// expect OVER_RELEASE 5
#import <Foundation/Foundation.h>
#import <objc/runtime.h>
@interface T:NSObject -(NSString*)mk; -(int)two:(int)x; @end @implementation T -(NSString*)mk{ return [NSString stringWithFormat:@"%d",4]; } -(int)two:(int)x{ return 2*x; } @end
int main(){ @autoreleasepool{ T*t=[T new]; NSInvocation*i=[NSInvocation invocationWithMethodSignature:[t methodSignatureForSelector:@selector(mk)]]; i.selector=@selector(mk); [i invokeWithTarget:t]; NSString*s; [i getReturnValue:&s]; puts(s.UTF8String); } return 0; }
