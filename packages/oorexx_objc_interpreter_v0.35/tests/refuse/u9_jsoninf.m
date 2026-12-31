// expect NSInvalidArgumentException 4
#import <Foundation/Foundation.h>
int main(){ @autoreleasepool{
[NSJSONSerialization dataWithJSONObject:@[@(1/0.0)] options:0 error:NULL]; } return 0; }
