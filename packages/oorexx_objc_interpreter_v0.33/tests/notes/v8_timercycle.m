// expect TIMER_LEFT 3
#import <Foundation/Foundation.h>
@interface T:NSObject{ NSTimer*t; } @end @implementation T -(id)init{ if((self=[super init])) t=[NSTimer scheduledTimerWithTimeInterval:1 target:self selector:@selector(tick:) userInfo:nil repeats:YES]; return self; } -(void)tick:(id)x{} -(void)dealloc{ [t invalidate]; } @end
int main(){ @autoreleasepool{ T*t=[T new]; (void)t; } return 0; }
