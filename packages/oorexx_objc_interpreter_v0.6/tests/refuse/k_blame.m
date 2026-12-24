// expect NOT_HERE 4
#import <Foundation/Foundation.h>
int main() { @autoreleasepool { NSArray *a = @[@1];
[a writeToFile:@"/tmp/x" atomically:YES]; } return 0; }
