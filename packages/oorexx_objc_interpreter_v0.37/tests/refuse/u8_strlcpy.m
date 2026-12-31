// expect OUT_OF_BOUNDS 4
#import <Foundation/Foundation.h>
#include <string.h>
int main(){ char b[4]; strlcpy(b,"abcdefgh",8); return 0; }
