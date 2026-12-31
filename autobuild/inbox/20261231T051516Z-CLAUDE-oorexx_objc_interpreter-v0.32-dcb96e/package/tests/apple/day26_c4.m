// -fno-objc-arc
#import <Foundation/Foundation.h>
@interface T : NSObject @end @implementation T - (void)dealloc { printf("~T "); [super dealloc]; } @end
int main(void) { NSAutoreleasePool *p = [NSAutoreleasePool new]; T *t = [T new]; void (^b)(void) = [^{ [t class]; } copy]; [t release]; printf("a "); [b release]; printf("b\n");
 t = [T new]; void (^c)(void) = ^{ [t class]; }; void (^d)(void) = [c copy]; [t release]; [d release]; printf("c\n"); 
 { T *v = [T new]; NSMutableArray *a = [NSMutableArray array]; [a addObject:[[^{ [v class]; } copy] autorelease]]; [v release]; [a removeAllObjects]; printf("d\n"); } [p drain]; printf("e\n"); return 0; }
