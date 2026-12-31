#import <Foundation/Foundation.h>
#import <objc/runtime.h>
@interface Sv:NSObject -(int)load:(int)x; @end @implementation Sv -(int)load:(int)x{ return x+1; } @end
@interface Sv(Log) @end @implementation Sv(Log) +(void)load{ method_exchangeImplementations(class_getInstanceMethod(self,@selector(load:)),class_getInstanceMethod(self,@selector(lg_load:))); } -(int)lg_load:(int)x{ printf("before %d\n",x); int r=[self lg_load:x]; printf("after %d\n",r); return r*100; } @end
int main(){ @autoreleasepool{ printf("%d\n",[[Sv new] load:4]); } return 0; }
