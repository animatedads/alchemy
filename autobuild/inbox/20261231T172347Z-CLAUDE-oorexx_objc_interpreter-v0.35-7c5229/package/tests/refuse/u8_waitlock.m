// expect UNLOCK_NOT_HELD 4
#import <Foundation/Foundation.h>
int main(){ @autoreleasepool{ NSCondition*c=[NSCondition new];
[c wait]; } return 0; }
