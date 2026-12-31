#import "Task.h"
NSErrorDomain const TaskErrorDomain = @"TaskError";
@interface Task ()
@property (nonatomic, readwrite) TaskState state;
@end
@implementation Task
+ (instancetype)taskWithTitle:(NSString *)t { Task *k = [[self alloc] init]; k->_title = [t copy]; return k; }
- (BOOL)finish:(NSError **)error {
  if (self.state == TaskStateDone) { if (error) *error = [NSError errorWithDomain:TaskErrorDomain code:1 userInfo:@{NSLocalizedDescriptionKey: [NSString stringWithFormat:@"%@ is done", self.title]}]; return NO; }
  self.state = TaskStateDone; [self.observer taskDidFinish:self]; return YES;
}
- (id)copyWithZone:(NSZone *)z { Task *k = [[self class] taskWithTitle:self.title]; k.state = self.state; return k; }
- (NSString *)description { return [NSString stringWithFormat:@"[%@] %@", self.state ? @"x" : @" ", self.title]; }
@end
