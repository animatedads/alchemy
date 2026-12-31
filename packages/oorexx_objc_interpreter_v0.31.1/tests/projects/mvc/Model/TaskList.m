#import "TaskList.h"
@implementation TaskList { NSMutableArray<Task *> *_tasks; }
- (instancetype)init { self = [super init]; if (self) _tasks = [NSMutableArray array]; return self; }
- (void)addTitles:(NSString *)first, ... {
  va_list a; va_start(a, first);
  for (NSString *s = first; s; s = va_arg(a, NSString *)) { Task *t = [Task taskWithTitle:s]; t.observer = self; [_tasks addObject:t]; }
  va_end(a);
}
- (Task *)objectAtIndexedSubscript:(NSUInteger)i { return _tasks[i]; }
- (NSUInteger)open { return [_tasks filteredArrayUsingPredicate:[NSPredicate predicateWithBlock:^BOOL(Task *t, NSDictionary *b) { return t.state == TaskStateOpen; }]].count; }
- (void)taskDidFinish:(Task *)task { if (self.onChange) self.onChange(self.open); }
- (NSUInteger)countByEnumeratingWithState:(NSFastEnumerationState *)s objects:(id __unsafe_unretained [])b count:(NSUInteger)n { return [_tasks countByEnumeratingWithState:s objects:b count:n]; }
@end
