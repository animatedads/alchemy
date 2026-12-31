// expect NO_BUNDLE 3
#import <Foundation/Foundation.h>
int main(void) { @autoreleasepool { [[NSBundle mainBundle] pathForResource:@"a" ofType:@"txt"]; } return 0; }
