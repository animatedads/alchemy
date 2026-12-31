// expect NSInvalidArgumentException 4
#import <Foundation/Foundation.h>
int main() { @autoreleasepool { id a = @[@1];
[a addObject:@2]; } return 0; }
