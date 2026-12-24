// expect UB_OVERFLOW 3
#import <Foundation/Foundation.h>
int main() { int x = INT_MAX; x++; printf("%d\n", x); return 0; }
