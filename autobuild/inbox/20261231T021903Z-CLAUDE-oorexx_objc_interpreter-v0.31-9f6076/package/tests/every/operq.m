#import <Foundation/Foundation.h>
int main(int argc, const char *argv[]) { @autoreleasepool {
NSOperationQueue *q=[NSOperationQueue new]; q.maxConcurrentOperationCount=1; __block int s=0; NSBlockOperation *a=[NSBlockOperation blockOperationWithBlock:^{ s+=1; }]; NSBlockOperation *b=[NSBlockOperation blockOperationWithBlock:^{ s*=10; }]; [b addDependency:a]; [q addOperations:@[a,b] waitUntilFinished:YES]; printf("%d\n",s);
} return 0; }
