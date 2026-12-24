// expect CAPTURED 3
#import <Foundation/Foundation.h>
int main() { int n = 0; void (^b)(void) = ^{ n = 1; }; b(); return n; }
