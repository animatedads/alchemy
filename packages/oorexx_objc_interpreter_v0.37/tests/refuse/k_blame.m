// expect NOT_HERE 4
#import <Foundation/Foundation.h>
int main() { @autoreleasepool { NSArray *a = @[@1];
[a sortUsingDescriptorsInPlace]; } return 0; }
