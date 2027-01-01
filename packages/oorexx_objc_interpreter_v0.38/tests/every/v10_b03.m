#import <Foundation/Foundation.h>
#import <dispatch/dispatch.h>
#import <objc/runtime.h>
#include <string.h>
#include <math.h>
int main(){ @autoreleasepool{ NSDateFormatter*f=[[NSDateFormatter alloc] init]; f.locale=[NSLocale localeWithLocaleIdentifier:@"en_US_POSIX"]; f.timeZone=[NSTimeZone timeZoneWithName:@"UTC"]; [f setDateFormat:@"yyyy-MM-dd'T'HH:mm:ssZ"]; NSDate*d=[f dateFromString:@"2024-03-10T08:05:09+0000"]; printf("%.0f\n",d.timeIntervalSince1970); f.dateFormat=@"EEEE, MMMM d, yyyy h:mm a"; puts([f stringFromDate:d].UTF8String); NSNumberFormatter*n=[NSNumberFormatter new]; n.locale=f.locale; n.numberStyle=NSNumberFormatterDecimalStyle; n.maximumFractionDigits=2; n.usesGroupingSeparator=YES; n.groupingSeparator=@","; n.groupingSize=3; puts([n stringFromNumber:@1234567.891].UTF8String); n.numberStyle=NSNumberFormatterPercentStyle; puts([n stringFromNumber:@0.256].UTF8String); printf("%d\n",[n numberFromString:@"abc"]==nil); } return 0; }
