// expect UNINITIALIZED 5
#import <Foundation/Foundation.h>
#import <objc/runtime.h>
@interface T:NSObject -(NSString*)mk; -(int)two:(int)x; @end @implementation T -(NSString*)mk{ return [NSString stringWithFormat:@"%d",4]; } -(int)two:(int)x{ return 2*x; } @end
int main(){ @autoreleasepool{ T*t=[T new]; NSInvocation*i=[NSInvocation invocationWithMethodSignature:[t methodSignatureForSelector:@selector(two:)]]; i.selector=@selector(two:); [i invokeWithTarget:t]; } return 0; }
