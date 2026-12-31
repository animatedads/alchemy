// expect TYPE 5
#import <Foundation/Foundation.h>
struct box { double a; int k; };
int main(void) { struct box b = { 1.5, 4 }; NSValue *v = [NSValue valueWithBytes:&b objCType:@encode(struct box)]; struct { char q; } z;
 [v getValue:&z]; return 0; }
