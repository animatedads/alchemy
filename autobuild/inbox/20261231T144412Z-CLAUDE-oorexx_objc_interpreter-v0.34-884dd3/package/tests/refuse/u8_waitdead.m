// expect DEADLOCK 4
#import <Foundation/Foundation.h>
int main(){ @autoreleasepool{ NSCondition*c=[NSCondition new]; [c lock];
[c wait]; } return 0; }
