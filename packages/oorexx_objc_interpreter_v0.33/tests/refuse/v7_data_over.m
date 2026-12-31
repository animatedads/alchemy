// expect OUT_OF_BOUNDS 5
#import <Foundation/Foundation.h>
#import <objc/runtime.h>
@interface T:NSObject -(NSString*)mk; -(int)two:(int)x; @end @implementation T -(NSString*)mk{ return [NSString stringWithFormat:@"%d",4]; } -(int)two:(int)x{ return 2*x; } @end
int main(){ @autoreleasepool{ short n=1; [[NSData dataWithBytes:"abcdef" length:6] getBytes:&n length:6]; printf("%d\n",n); } return 0; }
