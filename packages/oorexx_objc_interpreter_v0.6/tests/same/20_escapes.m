#import <Foundation/Foundation.h>
int main() { @autoreleasepool {
  char a[] = "a\001b\7\12\0415\x41\v\f\?"; const char *t = "\101\1024\60";
  for (int i = 0; i < (int)sizeof(a); i++) printf("%d ", a[i]);
  printf("\n%s %d %d %d %d\n", t, (int)strlen(t), '\0', '\101', '\61');
  NSString *s = @"x\101\tq\0419"; printf("%s %d\n", [s UTF8String], (int)s.length);
} return 0; }
