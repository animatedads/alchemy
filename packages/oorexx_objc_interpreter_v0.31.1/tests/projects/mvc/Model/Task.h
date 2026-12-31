#import <Foundation/Foundation.h>
typedef NS_ENUM(NSInteger, TaskState) { TaskStateOpen, TaskStateDone };
@protocol TaskObserver;
@interface Task : NSObject <NSCopying>
@property (nonatomic, copy, readonly) NSString *title;
@property (nonatomic, readonly) TaskState state;
@property (nonatomic, weak) id<TaskObserver> observer;
+ (instancetype)taskWithTitle:(NSString *)t;
- (BOOL)finish:(NSError **)error;
@end
@protocol TaskObserver <NSObject>
- (void)taskDidFinish:(Task *)task;
@end
FOUNDATION_EXPORT NSErrorDomain const TaskErrorDomain;
