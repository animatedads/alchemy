#import <Foundation/Foundation.h>
int main(int argc, const char *argv[]) { @autoreleasepool {
NSDate *d=[NSDate dateWithTimeIntervalSince1970:86400*365]; NSDateFormatter *f=[[NSDateFormatter alloc] init]; f.dateFormat=@"yyyy-MM-dd HH:mm"; f.timeZone=[NSTimeZone timeZoneForSecondsFromGMT:0]; printf("%s\n",[[f stringFromDate:d] UTF8String]); NSDate *q=[f dateFromString:@"2020-02-29 12:30"]; printf("%.0f\n",[q timeIntervalSince1970]);
} return 0; }
