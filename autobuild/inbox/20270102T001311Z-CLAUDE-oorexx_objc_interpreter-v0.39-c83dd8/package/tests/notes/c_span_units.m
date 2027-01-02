// expect SPAN_UNITS 6
#import <Foundation/Foundation.h>
#import <objc/runtime.h>

int main(void) { @autoreleasepool {
NSDateComponentsFormatter *f = [NSDateComponentsFormatter new]; f.unitsStyle = NSDateComponentsFormatterUnitsStyleFull; [f stringFromTimeInterval:864000];
} return 0; }
