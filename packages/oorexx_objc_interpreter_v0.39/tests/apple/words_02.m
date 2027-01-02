#import <Foundation/Foundation.h>
FOUNDATION_EXPORT NSString *const Kx; NSString *const Kx = @"k"; FOUNDATION_EXTERN int g; int g = 2; NS_INLINE int sq(int a) { return a*a; } FOUNDATION_STATIC_INLINE int tw(int a) { return a*2; }
int main(void) { NSLog(@"%@ %d %d", Kx, sq(3), tw(g));
return 0; }
