#import <Foundation/Foundation.h>
#include <stdio.h>
@interface A : NSObject { @private int p; @protected int q; @public int r; @package int s; } @property (nonatomic) int p; - (int)sum; @end
@interface A () { NSString *hidden; int extra; } @property (nonatomic, copy) NSString *more; @end
@implementation A { double d; id last; } @synthesize p = p; - (instancetype)init { if ((self = [super init])) { p = 1; q = 2; self->r = 3; s = 4; d = 0.5; extra = 7; hidden = @"h"; _more = @"m"; } return self; } - (int)sum { return p + q + r + s + extra + (int)(d * 2); } - (NSString *)description { return [NSString stringWithFormat:@"%@%@%@", hidden, self.more, last]; } @end
@interface B : A @end @implementation B - (int)sum { return [super sum] + q * 100; } @end
int main(void) { @autoreleasepool { A *a = [A new]; a->r = 30; printf("%d %s\n", [a sum], a.description.UTF8String); B *b = [[B alloc] init]; printf("%d %d\n", b.sum, b.p); int *pr = &a->r; *pr += 1; printf("%d\n", a->r); } return 0; }
