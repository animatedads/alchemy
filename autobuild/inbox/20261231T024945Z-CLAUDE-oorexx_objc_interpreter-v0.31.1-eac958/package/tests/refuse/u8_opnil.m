// expect NSInvalidArgumentException 4
#import <Foundation/Foundation.h>
int main(){ @autoreleasepool{ NSOperationQueue*q=[NSOperationQueue new]; NSOperation*o=nil;
[q addOperation:o]; } return 0; }
