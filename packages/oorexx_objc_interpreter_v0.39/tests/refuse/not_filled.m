// expect NOT_FILLED 4
#import <Foundation/Foundation.h>
int main(void) { @autoreleasepool { NSNumber *n = [[NSNumber alloc] init];
 printf("%d\n", [n intValue]); } return 0; }
