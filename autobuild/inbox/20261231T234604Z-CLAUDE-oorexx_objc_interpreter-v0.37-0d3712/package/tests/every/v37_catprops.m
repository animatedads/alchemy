// accessors in a category: the class still makes its variable; a property declared in a category gets nothing made
#import <Foundation/Foundation.h>
@interface A : NSObject
@property (nonatomic) int n;
@end
@interface A (Cat)
@property (nonatomic) int extra;
@end
@implementation A
- (void) own { _n = 5; }
@end
@interface A (Acc) @end
@implementation A (Acc)
- (int) n { return 100 + _n; }
- (void) setN: (int) v { _n = v; }
@end
int main(void) { A *a = [A new]; a.n = 3; printf("%d\n", a.n); @try { a.extra = 4; printf("%d\n", a.extra); } @catch (NSException *e) { printf("%s\n", [[e name] UTF8String]); } return 0; }
