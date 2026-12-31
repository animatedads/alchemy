#import "Shape.h"
int main() {
  @autoreleasepool {
    NSMutableArray<Shape *> *a = [NSMutableArray new];
    for (NSString *s in @[@"rect 3 4", @"circle 1.5", @"blob 1", @"rect 2 2"]) { Shape *x = [Shape shapeFromString:s]; if (x) [a addObject:x]; else NSLog(@"?%@", s); }
    a[0].style |= ShapeStyleFill | ShapeStyleStroke; [a sortUsingSelector:@selector(compare:)];
    NSLog(@"%@ %lu", [a componentsJoinedByString:@" "], (unsigned long)Shape.alive);
    NSLog(@"%.2f", [[a valueForKeyPath:@"@sum.area"] doubleValue]);
  }
  NSLog(@"%lu", (unsigned long)Shape.alive); return 0;
}
