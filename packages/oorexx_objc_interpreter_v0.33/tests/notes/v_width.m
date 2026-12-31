// expect VA_WIDTH 3
#import <Foundation/Foundation.h>
static long n(int a, ...) { va_list p; va_start(p, a); long f = va_arg(p, long); va_end(p); return f; }
int main() { return n(1, 2) > 1; }
