// expect USE_AFTER_FREE 5
#import <Foundation/Foundation.h>
#import <objc/runtime.h>
@interface T:NSObject -(NSString*)mk; -(int)two:(int)x; @end @implementation T -(NSString*)mk{ return [NSString stringWithFormat:@"%d",4]; } -(int)two:(int)x{ return 2*x; } @end
int main(){ @autoreleasepool{ NSMutableArray*l=[NSMutableArray new]; NSInvocation*i=[NSInvocation invocationWithMethodSignature:[l methodSignatureForSelector:@selector(addObject:)]]; i.selector=@selector(addObject:); { id o=[T new]; [i setArgument:&o atIndex:2]; } [i invokeWithTarget:l]; } return 0; }
