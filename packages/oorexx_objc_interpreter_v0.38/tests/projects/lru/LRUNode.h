#import <Foundation/Foundation.h>
@interface LRUNode : NSObject { @package id key; id value; __weak LRUNode *prev; LRUNode *next; }
@end
