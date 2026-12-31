#import <Foundation/Foundation.h>
int main(void) { @autoreleasepool {
 printf("%d %d\n", [NSRunLoop mainRunLoop] == [NSRunLoop currentRunLoop], CFRunLoopGetMain() == CFRunLoopGetCurrent());
 dispatch_after(dispatch_time(DISPATCH_TIME_NOW, NSEC_PER_MSEC), dispatch_get_main_queue(), ^{ printf("stop\n"); CFRunLoopStop(CFRunLoopGetMain()); });
 dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 5 * NSEC_PER_MSEC), dispatch_get_main_queue(), ^{ printf("late\n"); });
 CFRunLoopRun(); printf("back\n");
 printf("%d\n", CFRunLoopRunInMode(kCFRunLoopDefaultMode, 0, false) == kCFRunLoopRunTimedOut);
 printf("%d\n", CFRunLoopRunInMode(kCFRunLoopDefaultMode, 1, true) == kCFRunLoopRunHandledSource);
 __block int n = 0; NSTimer *t = [NSTimer timerWithTimeInterval:0.01 repeats:YES block:^(NSTimer *x) { if (++n == 3) CFRunLoopStop(CFRunLoopGetCurrent()); }];
 CFRunLoopAddTimer(CFRunLoopGetCurrent(), (__bridge CFRunLoopTimerRef)t, kCFRunLoopCommonModes);
 printf("%d %d\n", CFRunLoopRunInMode(kCFRunLoopDefaultMode, 10, false), n); 
 CFRunLoopPerformBlock(CFRunLoopGetMain(), kCFRunLoopDefaultMode, ^{ printf("block\n"); }); [[NSRunLoop mainRunLoop] performBlock:^{ printf("again\n"); }]; CFRunLoopWakeUp(CFRunLoopGetMain());
 [t invalidate]; [[NSRunLoop currentRunLoop] runUntilDate:[NSDate dateWithTimeIntervalSinceNow:0.01]];
 [[NSRunLoop currentRunLoop] performBlock:^{ CFRunLoopStop([[NSRunLoop currentRunLoop] getCFRunLoop]); }]; [[NSRunLoop currentRunLoop] performBlock:^{ printf("still\n"); }]; [[NSRunLoop currentRunLoop] runUntilDate:[NSDate dateWithTimeIntervalSinceNow:0.01]]; printf("end\n");
 dispatch_async(dispatch_get_global_queue(0, 0), ^{ printf("other %d\n", CFRunLoopRunInMode(kCFRunLoopDefaultMode, 0, true) == kCFRunLoopRunFinished); }); [NSThread sleepForTimeInterval:0.01];
 } return 0; }
