// expect DESCRIPTION_SHORT 6
#import <Foundation/Foundation.h>
#import <objc/runtime.h>

int main(void) { @autoreleasepool {
NSLog(@"%@", [NSCalendar calendarWithIdentifier:NSCalendarIdentifierGregorian]);
} return 0; }
