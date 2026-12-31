// expect UNIT_STONE 6
#import <Foundation/Foundation.h>
#import <objc/runtime.h>

int main(void) { @autoreleasepool {
[[[NSMeasurement alloc] initWithDoubleValue:1 unit:NSUnitMass.stones] measurementByConvertingToUnit:NSUnitMass.kilograms];
} return 0; }
