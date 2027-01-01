// -fno-objc-arc
#import <Foundation/Foundation.h>
@interface D : NSObject { int n; } @end @implementation D - (id)initN:(int)i { n = i; return [super init]; } - (void)dealloc { printf("%d ", n); [super dealloc]; } @end
static D *d(int i) { return [[[D alloc] initN:i] autorelease]; }
int main(void) { NSAutoreleasePool *p = [NSAutoreleasePool new]; NSArray *a = [[NSArray alloc] initWithObjects:d(1), d(2), d(3), nil]; NSMutableArray *m = [[NSMutableArray alloc] initWithObjects:d(4), d(5), d(6), nil]; NSArray *e = [NSArray arrayWithObjects:d(7), d(8), nil]; (void)e; [p release]; puts("|"); [a release]; puts("|"); [m release]; puts("|"); return 0; }
