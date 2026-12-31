// expect NSInvalidArgumentException 6
#import <Foundation/Foundation.h>
#import <objc/runtime.h>
@interface T:NSObject -(NSString*)mk; -(int)two:(int)x; @end @implementation T -(NSString*)mk{ return [NSString stringWithFormat:@"%d",4]; } -(int)two:(int)x{ return 2*x; } @end
@interface X:NSProxy @end @implementation X @end
int main(){ @autoreleasepool{ [(id)[X alloc] length]; } return 0; }
