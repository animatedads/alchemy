// expect NOT_HERE 4
#import <Foundation/Foundation.h>
int main(void) { @autoreleasepool {
  NSLog(@"%@", [@"istanbul" uppercaseStringWithLocale:[NSLocale localeWithLocaleIdentifier:@"tr_TR"]]);
} return 0; }
