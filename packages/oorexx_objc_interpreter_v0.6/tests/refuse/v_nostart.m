// expect UNINITIALIZED 3
#import <Foundation/Foundation.h>
static int n(int a, ...) { va_list p; return va_arg(p, int); }
int main() { return n(1, 2) > 1; }
