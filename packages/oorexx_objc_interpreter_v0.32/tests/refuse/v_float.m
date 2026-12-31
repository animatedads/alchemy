// expect VA_LIST 3
#import <Foundation/Foundation.h>
static float n(int a, ...) { va_list p; va_start(p, a); float f = va_arg(p, float); va_end(p); return f; }
int main() { return n(1, 2.0f) > 1; }
