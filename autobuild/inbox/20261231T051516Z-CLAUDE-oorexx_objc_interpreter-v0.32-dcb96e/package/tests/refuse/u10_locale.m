// expect NOT_HERE 4
#import <Foundation/Foundation.h>
int main(){ @autoreleasepool{ NSDateFormatter*f=[NSDateFormatter new];
f.locale=[NSLocale localeWithLocaleIdentifier:@"fr_FR"]; f.dateFormat=@"MMMM"; NSLog(@"%@",[f stringFromDate:[NSDate date]]); } return 0; }
