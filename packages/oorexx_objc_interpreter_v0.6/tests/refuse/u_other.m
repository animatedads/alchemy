// expect UNSUPPORTED 4
#import <Foundation/Foundation.h>
int main() { union { int i; float f; } u; u.f = 1;
return u.i; }
