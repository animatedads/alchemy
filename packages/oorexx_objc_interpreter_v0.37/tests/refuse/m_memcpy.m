// expect OUT_OF_BOUNDS 4
#import <Foundation/Foundation.h>
int main() { int a[2], b[3] = {1, 2, 3};
memcpy(a, b, sizeof(b)); return a[0]; }
