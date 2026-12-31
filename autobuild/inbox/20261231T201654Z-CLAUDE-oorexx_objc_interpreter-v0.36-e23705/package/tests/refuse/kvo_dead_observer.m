// expect USE_AFTER_FREE 9
#import <Foundation/Foundation.h>
#import <dispatch/dispatch.h>
@interface A : NSObject @property int n; @end
@implementation A @end
@interface W : NSObject @end
@implementation W - (void)observeValueForKeyPath:(NSString *)k ofObject:(id)o change:(NSDictionary *)c context:(void *)x { } @end
int main() { @autoreleasepool { A *a = [A new]; { W *w = [W new]; [a addObserver:w forKeyPath:@"n" options:0 context:NULL]; }
  a.n = 1; } return 0; }
