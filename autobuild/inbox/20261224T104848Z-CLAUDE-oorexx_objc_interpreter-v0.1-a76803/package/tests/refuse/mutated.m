// expect NSGenericException 4
#import <Foundation/Foundation.h>
int main() { @autoreleasepool { NSMutableArray *a = [@[@1, @2, @3] mutableCopy];
  for (id x in a) [a removeObject:x]; } return 0; }
