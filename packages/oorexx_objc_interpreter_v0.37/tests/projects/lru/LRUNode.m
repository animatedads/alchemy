#import "LRUNode.h"
@implementation LRUNode
- (NSString *)description { return [NSString stringWithFormat:@"%@=%@%@", key, value, next ? [@"," stringByAppendingString:next.description] : @""]; }
@end
