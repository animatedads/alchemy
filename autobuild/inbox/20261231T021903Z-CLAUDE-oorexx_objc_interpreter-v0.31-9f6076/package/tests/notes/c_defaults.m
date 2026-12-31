// expect DEFAULTS 6
#import <Foundation/Foundation.h>
#import <objc/runtime.h>

int main(void) { @autoreleasepool {
[[NSUserDefaults standardUserDefaults] objectForKey:@"a"];
} return 0; }
