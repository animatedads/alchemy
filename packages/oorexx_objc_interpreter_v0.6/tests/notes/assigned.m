// expect ASSIGNED_IN_TEST 3
#import <Foundation/Foundation.h>
int main() { int x = 0; if (x = 5) printf("%d\n", x); return 0; }
