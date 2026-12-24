// expect UNSUPPORTED 4
#import <Foundation/Foundation.h>
#import <dispatch/dispatch.h>
int main() { int x = 0x12345678; unsigned char *p = (unsigned char *)&x; return p[0]; }
