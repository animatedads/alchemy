// expect SPAN_ROUNDED 6
#import <Foundation/Foundation.h>
#import <objc/runtime.h>

int main(void) { @autoreleasepool {
NSDateComponentsFormatter *f = [NSDateComponentsFormatter new]; f.unitsStyle = NSDateComponentsFormatterUnitsStyleFull; f.allowedUnits = NSCalendarUnitHour | NSCalendarUnitMinute | NSCalendarUnitSecond; f.maximumUnitCount = 1; [f stringFromTimeInterval:5025];
} return 0; }
