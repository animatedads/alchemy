#import <Foundation/Foundation.h>
#include <float.h>
#include <math.h>
@interface Tk:NSObject{ int n; } @property(strong) NSTimer*t; @end @implementation Tk -(void)start{ self.t=[NSTimer scheduledTimerWithTimeInterval:0.01 target:self selector:@selector(tick:) userInfo:@"u" repeats:YES]; } -(void)tick:(NSTimer*)t{ printf("tick %d %s\n",++n,[t.userInfo UTF8String]); if(n==3){ [t invalidate]; self.t=nil; } } @end
int main(){ @autoreleasepool{ Tk*k=[Tk new]; [k start]; while(k.t) [[NSRunLoop currentRunLoop] runUntilDate:[NSDate dateWithTimeIntervalSinceNow:0.02]]; puts("done"); } return 0; }
