// -fno-objc-arc
#import <Foundation/Foundation.h>
#include <setjmp.h>
@interface D : NSObject { int n; } + (D *)d:(int)k; @end
@implementation D + (D *)d:(int)k { D *x = [[self alloc] init]; x->n = k; return [x autorelease]; } - (void)dealloc { printf("bye %d\n", n); [super dealloc]; } @end
static jmp_buf j; static int f(int k) { D *a = [D d:k]; NSMutableArray *l = [NSMutableArray array]; [l addObject:a]; if (k == 3) longjmp(j, 1); if (k == 5) [NSException raise:@"x" format:@"y"]; return f(k + 1) + (int)[l count]; }
int main(void) { NSAutoreleasePool *p = [NSAutoreleasePool new]; if (!setjmp(j)) f(1); printf("back\n"); [p release]; printf("next\n"); p = [NSAutoreleasePool new]; NS_DURING f(4); NS_HANDLER printf("%s\n", [[localException reason] UTF8String]); NS_ENDHANDLER [p release]; printf("end\n"); return 0; }
