#import <Foundation/Foundation.h>
@interface Context : NSObject { NSMutableArray *frames; } + (id)contextWithDictionary:(NSDictionary *)d; - (void)push:(NSDictionary *)d; - (void)pop; - (id)valueAt:(NSString *)path; @end
