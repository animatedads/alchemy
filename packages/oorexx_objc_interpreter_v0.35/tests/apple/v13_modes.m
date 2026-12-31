#import <Foundation/Foundation.h>
int main(void) { printf("%s %s\n", NSRunLoopCommonModes.UTF8String, NSDefaultRunLoopMode.UTF8String); NSTimer *t = [NSTimer timerWithTimeInterval:1 repeats:NO block:^(NSTimer *x) { printf("t\n"); }]; [[NSRunLoop currentRunLoop] addTimer:t forMode:NSRunLoopCommonModes]; [[NSRunLoop currentRunLoop] runUntilDate:[NSDate dateWithTimeIntervalSinceNow:2]]; return 0; }
