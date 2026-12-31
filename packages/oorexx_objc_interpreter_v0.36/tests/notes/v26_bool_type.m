// expect BOOL_TYPE 4
#import <Foundation/Foundation.h>
#include <string.h>
int main(void) { NSNumber *n = @YES; printf("%d %d\n", strcmp(n.objCType, @encode(BOOL)) == 0, strcmp(n.objCType, [@NO objCType]) == 0); return 0; }
