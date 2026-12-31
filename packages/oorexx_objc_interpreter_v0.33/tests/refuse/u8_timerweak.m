// expect NOT_HERE 5
#import <Foundation/Foundation.h>
int main(){ @autoreleasepool{ NSObject*o=[NSObject new];
[NSTimer scheduledTimerWithTimeInterval:0 target:o selector:@selector(nope:) userInfo:nil repeats:NO];
[[NSRunLoop currentRunLoop] runUntilDate:[NSDate dateWithTimeIntervalSinceNow:1]]; } return 0; }
