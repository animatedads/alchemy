// expect OBSERVED_TO_THE_END 8
#import <Foundation/Foundation.h>
#import <dispatch/dispatch.h>
@interface A : NSObject @property int n; @end
@implementation A @end
@interface W : NSObject @end
@implementation W - (void)observeValueForKeyPath:(NSString *)k ofObject:(id)o change:(NSDictionary *)c context:(void *)x { printf("told\n"); } @end
int main() { @autoreleasepool { W *w = [W new]; { A *a = [A new]; [a addObserver:w forKeyPath:@"n" options:0 context:NULL]; a.n = 1;
  } } return 0; }
