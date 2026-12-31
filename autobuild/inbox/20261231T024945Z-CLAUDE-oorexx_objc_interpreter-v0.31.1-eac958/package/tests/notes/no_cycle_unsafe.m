// expect NOTHING
#import <Foundation/Foundation.h>
@interface A : NSObject @property (copy) void (^b)(void); @property int n; @end
@implementation A - (void)go { __unsafe_unretained A *me = self; self.b = ^{ me.n++; }; self.b(); } - (void)dealloc { printf("gone\n"); } @end
int main(void) { @autoreleasepool { A *a = [A new]; [a go]; } return 0; }
