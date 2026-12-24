// expect UNSUPPORTED 4
#import <Foundation/Foundation.h>
int main() { union { int i; float f; } u; u.i = 1; u.f = 2;
return u.i; }
