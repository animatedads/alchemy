#import <Foundation/Foundation.h>
int main(void) { NSString *s = @"a\n\
b\
c"; printf("%s\n%d\n", s.UTF8String, __LINE__); return 0; }
