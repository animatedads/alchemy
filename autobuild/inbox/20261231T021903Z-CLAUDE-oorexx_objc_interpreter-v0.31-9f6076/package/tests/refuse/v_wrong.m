// expect VA_LIST 3
#import <Foundation/Foundation.h>
static double n(int a, ...) { va_list p; va_start(p, a); double f = va_arg(p, double); va_end(p); return f; }
int main() { return n(1, 2) > 1; }
