// expect DEFAULTS_ALL 6
#import <Foundation/Foundation.h>
#import <objc/runtime.h>

int main(void) { @autoreleasepool {
[[NSUserDefaults standardUserDefaults] dictionaryRepresentation];
} return 0; }
