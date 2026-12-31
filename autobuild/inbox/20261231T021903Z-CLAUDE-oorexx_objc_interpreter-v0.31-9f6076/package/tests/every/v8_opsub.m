#import <Foundation/Foundation.h>
#include <float.h>
#include <math.h>
@interface Dbl:NSOperation @property int in; @property(readonly) int out; @end @implementation Dbl -(void)main{ if(self.isCancelled) return; _out=_in*2; } @end
int main(){ @autoreleasepool{ NSOperationQueue*q=[NSOperationQueue new]; Dbl*a=[Dbl new],*b=[Dbl new]; a.in=4; b.in=5; b.completionBlock=^{}; [b cancel]; [q addOperation:a]; [q addOperation:b]; [q waitUntilAllOperationsAreFinished]; printf("%d %d %d %d\n",a.out,b.out,a.isFinished,b.isCancelled); Dbl*c=[Dbl new]; c.in=9; [c start]; printf("%d\n",c.out); } return 0; }
