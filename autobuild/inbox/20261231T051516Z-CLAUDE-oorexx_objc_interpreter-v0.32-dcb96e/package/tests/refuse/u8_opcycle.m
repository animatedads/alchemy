// expect DEADLOCK 5
#import <Foundation/Foundation.h>
int main(){ @autoreleasepool{ NSOperation*a=[NSBlockOperation blockOperationWithBlock:^{}],*b=[NSBlockOperation blockOperationWithBlock:^{}]; [a addDependency:b]; [b addDependency:a];
NSOperationQueue*q=[NSOperationQueue new];
[q addOperations:@[a,b] waitUntilFinished:YES]; } return 0; }
