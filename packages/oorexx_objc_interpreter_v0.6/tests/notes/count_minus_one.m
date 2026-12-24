// expect UNSIGNED_WRAP 4
#import <Foundation/Foundation.h>
int main() { @autoreleasepool { NSArray *a = @[]; int n = 0;
  for (NSUInteger i = 0; i < a.count - 1; i++) { if (++n == 3) break; }
  printf("%d\n", n); } return 0; }
