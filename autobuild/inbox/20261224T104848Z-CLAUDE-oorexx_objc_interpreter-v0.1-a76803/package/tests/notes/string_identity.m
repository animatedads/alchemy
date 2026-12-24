// expect STRING_IDENTITY 5
#import <Foundation/Foundation.h>
int main() { @autoreleasepool { NSString *a = @"ab";
  NSString *b = [NSString stringWithFormat:@"a%@", @"b"];
  if (a == b) printf("same\n"); else printf("not the same\n"); } return 0; }
