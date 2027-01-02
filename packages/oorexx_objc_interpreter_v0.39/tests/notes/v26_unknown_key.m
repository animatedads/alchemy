// expect UNKNOWN_KEY 3
#import <Foundation/Foundation.h>
int main(void) { @try { [@"abc" valueForKey:@"colour"]; } @catch (NSException *e) { printf("%s\n", e.name.UTF8String); } printf("%s\n", [[@"abc" valueForKey:@"length"] description].UTF8String); return 0; }
