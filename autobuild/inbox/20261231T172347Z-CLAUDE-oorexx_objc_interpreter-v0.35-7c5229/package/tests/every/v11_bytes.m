#import <Foundation/Foundation.h>
int main() { int x = 0x12345678; unsigned char *p = (unsigned char *)&x; printf("%x %x %x %x\n", p[0], p[1], p[2], p[3]); p[1] = 0xff; printf("%x\n", x); return 0; }
