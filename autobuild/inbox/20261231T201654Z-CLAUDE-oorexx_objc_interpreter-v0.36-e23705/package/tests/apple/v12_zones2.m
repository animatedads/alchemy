#import <Foundation/Foundation.h>
int main(void) { @autoreleasepool {
 NSTimeZone *n=[NSTimeZone timeZoneWithName:@"America/New_York"], *k=[NSTimeZone timeZoneWithAbbreviation:@"PST"], *q=[NSTimeZone timeZoneWithName:@"Nowhere/Land"]; NSDate *d=[NSDate dateWithTimeIntervalSince1970:1767625445];
 printf("%s %s %d %d\n",n.name.UTF8String,k.name.UTF8String,q==nil,[n isEqualToTimeZone:[NSTimeZone timeZoneWithName:@"America/New_York"]]);
 printf("%.0f %s\n",[n nextDaylightSavingTimeTransitionAfterDate:d].timeIntervalSince1970,[n abbreviationForDate:d].UTF8String); printf("%d %d\n",[NSTimeZone knownTimeZoneNames].count>400,[[NSTimeZone knownTimeZoneNames] containsObject:@"Europe/London"]);
 NSCalendar *c=[[NSCalendar alloc] initWithCalendarIdentifier:NSCalendarIdentifierGregorian]; c.timeZone=n; c.locale=[NSLocale localeWithLocaleIdentifier:@"en_US"]; c.firstWeekday=1;
 NSDateComponents *x=[NSDateComponents new]; printf("%d %d\n",x.year==NSDateComponentUndefined,x.nanosecond==NSDateComponentUndefined); x.year=2026; x.month=3; x.day=8; x.hour=12; x.timeZone=[NSTimeZone timeZoneWithName:@"Asia/Tokyo"]; x.calendar=c; printf("%.0f\n",x.date.timeIntervalSince1970); 
 x=[NSDateComponents new]; x.year=2026; x.month=11; x.weekday=5; x.weekdayOrdinal=4; printf("%.0f\n",[c dateFromComponents:x].timeIntervalSince1970); x=[NSDateComponents new]; x.yearForWeekOfYear=2026; x.weekOfYear=10; x.weekday=3; printf("%.0f\n",[c dateFromComponents:x].timeIntervalSince1970);
 x=[NSDateComponents new]; x.day=1; NSDate *b=[NSDate dateWithTimeIntervalSince1970:1772908200]; printf("%.0f\n",[c dateByAddingComponents:x toDate:b options:0].timeIntervalSince1970); x.day=NSDateComponentUndefined; x.hour=24; printf("%.0f\n",[c dateByAddingComponents:x toDate:b options:0].timeIntervalSince1970);
 printf("%.0f\n",[c dateByAddingUnit:NSCalendarUnitMonth value:1 toDate:[NSDate dateWithTimeIntervalSince1970:1769900000] options:0].timeIntervalSince1970);
 NSDateFormatter *f=[NSDateFormatter new]; f.locale=[NSLocale localeWithLocaleIdentifier:@"en_US"]; printf("%s %s %lu\n",[f.shortMonthSymbols componentsJoinedByString:@","].UTF8String,[f.weekdaySymbols componentsJoinedByString:@","].UTF8String,f.monthSymbols.count); f.timeZone=n; f.AMSymbol=@"vm"; f.PMSymbol=@"nm"; f.dateFormat=@"h a"; printf("%s\n",[f stringFromDate:d].UTF8String);
 printf("%lu %lu\n",[c minimumRangeOfUnit:NSCalendarUnitDay].length,[c maximumRangeOfUnit:NSCalendarUnitDay].length);
 NSRegularExpression *r=[NSRegularExpression regularExpressionWithPattern:@"a" options:0 error:NULL]; printf("%d\n",[r firstMatchInString:@"cat" options:0 range:NSMakeRange(0,3)].resultType==NSTextCheckingTypeRegularExpression);
} return 0; }
