#import <Foundation/Foundation.h>
#import <dispatch/dispatch.h>
#include <math.h>
@interface D:NSObject{ @public int n; } @end @implementation D -(void)hit:(id)x{ n++; printf("hit %s\n",[x description].UTF8String); } -(void)dealloc{ puts("~D"); } @end
int main(){ @autoreleasepool{ D*d=[D new]; [d performSelector:@selector(hit:) withObject:@"late" afterDelay:0.05]; [d performSelector:@selector(hit:) withObject:@"soon" afterDelay:0.01]; [d performSelector:@selector(hit:) withObject:@"never" afterDelay:0.02]; [NSObject cancelPreviousPerformRequestsWithTarget:d selector:@selector(hit:) object:@"never"]; __block int k=0; NSTimer*t=[NSTimer scheduledTimerWithTimeInterval:0.03 repeats:NO block:^(NSTimer*q){ k++; puts("block"); }]; printf("%d\n",t.isValid); [[NSRunLoop currentRunLoop] runUntilDate:[NSDate dateWithTimeIntervalSinceNow:0.2]]; printf("%d %d %d\n",d->n,k,t.isValid); } puts("end"); return 0; }
