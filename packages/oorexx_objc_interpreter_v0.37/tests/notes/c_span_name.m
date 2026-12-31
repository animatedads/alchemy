// expect SPAN_NAME 6
#import <Foundation/Foundation.h>
#import <objc/runtime.h>

int main(void) { @autoreleasepool {
NSDateComponentsFormatter *f = [NSDateComponentsFormatter new]; f.unitsStyle = NSDateComponentsFormatterUnitsStyleAbbreviated; f.allowedUnits = NSCalendarUnitMonth; NSDateComponents *k = [NSDateComponents new]; k.month = 2; [f stringFromDateComponents:k];
} return 0; }
