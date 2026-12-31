#import <Foundation/Foundation.h>
#import <dispatch/dispatch.h>
#include <math.h>
@interface Dl:NSOperation @property(copy) NSString*n; @property(strong) NSMutableArray*log; @end @implementation Dl -(void)main{ @synchronized(self.log){ [self.log addObject:self.n]; } } @end
int main(){ @autoreleasepool{ NSMutableArray*log=[NSMutableArray new]; Dl*(^mk)(NSString*)=^(NSString*s){ Dl*d=[Dl new]; d.n=s; d.log=log; return d; }; Dl*a=mk(@"a"),*b=mk(@"b"),*c=mk(@"c"); [a addDependency:b]; [b addDependency:c]; NSOperationQueue*q=[NSOperationQueue new]; [q addOperation:a]; [q addOperation:b]; [q addOperation:c]; [q waitUntilAllOperationsAreFinished]; printf("%s %lu %d\n",[[log componentsJoinedByString:@">"] UTF8String],(unsigned long)a.dependencies.count,a.isFinished); @try{ [q addOperation:a]; }@catch(NSException*e){ puts("again"); } } return 0; }
