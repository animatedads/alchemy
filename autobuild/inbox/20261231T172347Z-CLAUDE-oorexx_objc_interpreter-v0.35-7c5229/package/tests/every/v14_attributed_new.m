#import <Foundation/Foundation.h>
int main(void) { @autoreleasepool {
  NSAttributedString *a = [NSAttributedString new], *b = [a copy];
  printf("%lu %d\n", (unsigned long)a.length, [a isEqual:b]);
  printf("%d\n", [a isEqual:[a mutableCopy]]);
} return 0; }
