#import <Foundation/Foundation.h>
#include <float.h>
#include <math.h>
@interface Wk:NSObject{ @public int sum; NSCondition*c; BOOL done; } @end @implementation Wk -(void)run:(NSNumber*)n{ @autoreleasepool{ for(int i=1;i<=n.intValue;i++) sum+=i; [c lock]; done=YES; [c signal]; [c unlock]; } } @end
int main(){ @autoreleasepool{ Wk*w=[Wk new]; w->c=[NSCondition new]; [NSThread detachNewThreadSelector:@selector(run:) toTarget:w withObject:@10]; [w->c lock]; while(!w->done) [w->c wait]; [w->c unlock]; printf("%d %d\n",w->sum,[NSThread isMainThread]); } return 0; }
