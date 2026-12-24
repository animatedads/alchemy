// expect NEAR_SELECTOR 4
#import <Foundation/Foundation.h>
int main() { @autoreleasepool { id s = @"abc";
  @try { [s uppercasestring]; } @catch (NSException *e) { printf("%s\n", [e.name UTF8String]); } } return 0; }
