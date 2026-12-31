#import "Model.h"
@interface Address : NSObject <JSONModel>
@property (copy) NSString *city;
@end
@interface Person : NSObject <JSONModel>
@property (copy) NSString *name; @property NSInteger age; @property (strong) Address *address; @property (copy) NSArray<Person *> *children;
@end
