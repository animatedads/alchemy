// expect PROGRAMS 4
#import <Foundation/Foundation.h>
int main(void) { @autoreleasepool { NSTask *t = [NSTask new]; t.launchPath = @"/bin/ls";
@try { [t launch]; } @catch (NSException *e) { } } return 0; }
