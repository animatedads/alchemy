// expect CHANGE_NESTED 6
#import <Foundation/Foundation.h>
#import <objc/runtime.h>
@interface W : NSObject @end @implementation W - (void)observeValueForKeyPath:(id)k ofObject:(id)o change:(id)c context:(void *)x { } @end @interface A : NSObject @property int v; @end @implementation A @end
int main(void) { @autoreleasepool {
A *a = [A new]; W *w = [W new]; [a addObserver:w forKeyPath:@"v" options:0 context:NULL]; [a willChangeValueForKey:@"v"]; [a willChangeValueForKey:@"v"]; [a didChangeValueForKey:@"v"]; [a didChangeValueForKey:@"v"]; [a removeObserver:w forKeyPath:@"v"];
} return 0; }
