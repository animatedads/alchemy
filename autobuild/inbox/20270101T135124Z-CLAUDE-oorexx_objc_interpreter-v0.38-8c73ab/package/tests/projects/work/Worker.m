#import "Worker.h"
@interface Job : NSOperation { @public int cost; } @property (copy) NSString *label; @property (readonly) int result; @end
@implementation Job
- (void)main { if (self.isCancelled) return; int s = 0; for (int i = 0; i < cost; i++) s += i; _result = s + checksum(self.label.UTF8String); }
@end
@implementation Worker { NSOperationQueue *_q; NSMutableArray<Job *> *_jobs; }
- (id)init { if ((self = [super init])) { _q = [NSOperationQueue new]; _q.maxConcurrentOperationCount = WORK_LIMIT; _jobs = [NSMutableArray array]; } return self; }
- (void)add:(NSString *)n cost:(int)c { Job *j = [Job new]; j.label = n; j->cost = c; [j addDependency:_jobs.lastObject ?: [NSBlockOperation blockOperationWithBlock:^{}]]; if (!_jobs.count) [j removeDependency:j.dependencies[0]]; [_jobs addObject:j]; }
- (NSDictionary *)run { [_q addOperations:_jobs waitUntilFinished:YES]; NSMutableDictionary *d = [NSMutableDictionary new]; for (Job *j in _jobs) d[j.label] = @(j.result); return d; }
@end
