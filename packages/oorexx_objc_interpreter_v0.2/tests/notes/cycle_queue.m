// expect RETAIN_CYCLE 6
#import <Foundation/Foundation.h>
#import <dispatch/dispatch.h>
@interface V : NSObject { @public dispatch_block_t work; } @property int n; @end
@implementation V @end
int main() { @autoreleasepool { V *v = [V new]; v->work = ^{ v.n++; }; dispatch_sync(dispatch_get_global_queue(0, 0), v->work); } return 0; }
