@import Foundation;
typedef NS_OPTIONS(NSUInteger, TaskFlags) { TaskFlagNone = 0, TaskFlagUrgent = 1 << 0, TaskFlagRepeats = 1 << 1, TaskFlagAll = ~0UL };
typedef NS_ENUM(int8_t, TaskState) { TaskWaiting, TaskRunning, TaskDone, TaskFailed = -1 };
@protocol TaskRunner; @class TaskLog;
@interface Task : NSObject
@property (nonatomic, copy) NSString *title; @property (nonatomic) TaskFlags flags; @property (atomic, readonly) TaskState state; @property (nonatomic, getter=isUrgent, readonly) BOOL urgent; @property (nonatomic, strong, readonly) NSMutableArray<Task *> *needs; @property (nonatomic, copy) NSInteger (^body)(__kindof id<TaskRunner> runner, Task *me);
+ (instancetype)taskWithTitle:(NSString *)t body:(NSInteger (^)(id<TaskRunner>, Task *))b; - (instancetype)after:(Task *)t, ...;
@end
@protocol TaskRunner <NSObject> @required - (void)add:(Task *)t; @property (readonly) TaskLog *log; @optional - (BOOL)shouldRun:(Task *)t; @end
@interface TaskLog : NSObject - (void)write:(NSString *)f, ... NS_FORMAT_FUNCTION(1, 2); @property (readonly, copy) NSArray<NSString *> *lines; @end
@interface Runner : NSObject <TaskRunner> - (NSUInteger)runAll; @end
