#import <dispatch/dispatch.h>
#import <Foundation/Foundation.h>
typedef void (^Done)(int n);
@interface Dl : NSObject @property (nonatomic,copy) Done done; @property (nonatomic,assign) int total; - (void)run; @end
@implementation Dl
- (void)run { dispatch_semaphore_t s=dispatch_semaphore_create(0); dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT,0),^{ self.done(4); dispatch_semaphore_signal(s); }); dispatch_semaphore_wait(s,DISPATCH_TIME_FOREVER); }
@end
int main(int argc, const char *argv[]) { @autoreleasepool {
Dl *d=[Dl new]; __weak Dl *w=d; d.done=^(int n){ __strong Dl *s=w; if(!s) return; s.total+=n; }; [d run]; printf("%d\n",d.total);
} return 0; }
