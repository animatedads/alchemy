// expect NSInternalInconsistencyException 5
#import <Foundation/Foundation.h>
#import <dispatch/dispatch.h>
@interface A : NSObject @property int n; @end @implementation A @end
int main() { @autoreleasepool { A *a = [A new]; NSObject *w = [NSObject new]; [a addObserver:w forKeyPath:@"n" options:0 context:NULL]; a.n = 1; } return 0; }
