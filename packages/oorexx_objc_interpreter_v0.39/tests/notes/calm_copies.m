// expect NOTHING 0
#import <Foundation/Foundation.h>
@interface D : NSObject @end @implementation D - (void)dealloc { printf("gone\n"); } @end
int main(void) { @autoreleasepool { NSOrderedSet *o = [[NSOrderedSet orderedSetWithObject:[D new]] copy]; NSSortDescriptor *s = [[NSSortDescriptor sortDescriptorWithKey:@"a" ascending:YES] copy]; NSMeasurement *m = [[[NSMeasurement alloc] initWithDoubleValue:1 unit:NSUnitLength.meters] copy]; printf("%d %d %g\n", (int)o.count, s.ascending, m.doubleValue); } return 0; }
