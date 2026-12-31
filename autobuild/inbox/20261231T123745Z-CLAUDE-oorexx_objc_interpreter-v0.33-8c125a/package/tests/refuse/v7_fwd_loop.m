// expect STACK_DEPTH 5
#import <Foundation/Foundation.h>
#import <objc/runtime.h>
@interface T:NSObject -(NSString*)mk; -(int)two:(int)x; @end @implementation T -(NSString*)mk{ return [NSString stringWithFormat:@"%d",4]; } -(int)two:(int)x{ return 2*x; } @end
@interface F:NSObject @end @implementation F -(NSMethodSignature*)methodSignatureForSelector:(SEL)s{ return [NSMethodSignature signatureWithObjCTypes:"v@:"]; } -(void)forwardInvocation:(NSInvocation*)i{ [i invokeWithTarget:self]; } @end
int main(){ @autoreleasepool{ [(id)[F new] performSelector:@selector(count)]; } return 0; }
