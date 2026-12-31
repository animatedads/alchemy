// expect MONTH_END 3
#import <Foundation/Foundation.h>
int main(void) { @autoreleasepool { NSCalendarDate *d = [NSCalendarDate dateWithYear:2003 month:1 day:31 hour:0 minute:0 second:0 timeZone:nil]; [d dateByAddingYears:0 months:1 days:0 hours:0 minutes:0 seconds:0]; } return 0; }
