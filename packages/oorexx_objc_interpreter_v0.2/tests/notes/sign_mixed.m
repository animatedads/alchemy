// expect SIGN_MIXED 4
#import <Foundation/Foundation.h>
int main() { @autoreleasepool { NSArray *a = @[]; int i = -1;
  if (i < a.count) printf("less\n"); else printf("not less\n"); } return 0; }
