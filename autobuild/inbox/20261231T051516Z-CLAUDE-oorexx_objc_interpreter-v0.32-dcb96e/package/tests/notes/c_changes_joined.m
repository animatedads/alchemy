// expect CHANGES_JOINED 6
#import <Foundation/Foundation.h>
#import <objc/runtime.h>
@interface W : NSObject @end @implementation W - (void)observeValueForKeyPath:(id)k ofObject:(id)o change:(id)c context:(void *)x { } @end @interface A : NSObject @property NSMutableArray *l; @end @implementation A @end
int main(void) { @autoreleasepool {
A *a = [A new]; a.l = [@[@1, @2, @3] mutableCopy]; W *w = [W new]; [a addObserver:w forKeyPath:@"l" options:0 context:NULL]; [[a mutableArrayValueForKey:@"l"] removeAllObjects]; [a removeObserver:w forKeyPath:@"l"];
} return 0; }
