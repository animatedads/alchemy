#import "Task.h"
@interface TaskList : NSObject <TaskObserver, NSFastEnumeration>
@property (nonatomic, copy) void (^onChange)(NSUInteger left);
- (void)addTitles:(NSString *)first, ... NS_REQUIRES_NIL_TERMINATION;
- (Task *)objectAtIndexedSubscript:(NSUInteger)i;
@property (nonatomic, readonly) NSUInteger open;
@end
