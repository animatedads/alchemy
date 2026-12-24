// expect VA_LIST 3
#import <Foundation/Foundation.h>
static int n(NSString *a, ...) { va_list p; va_start(p, a); int k = 0; while (a) { k++; a = va_arg(p, NSString *); } va_end(p); return k; }
int main() { @autoreleasepool { return n(@"a", @"b"); } }
