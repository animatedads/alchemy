#import <Foundation/Foundation.h>
#import <objc/runtime.h>
#include <stdio.h>
@interface Q : NSObject { NSMutableArray<NSString *> *_w; } @property (nonatomic, readonly) Q *(^where)(NSString *, id); @property (nonatomic, readonly) Q *(^limit)(NSUInteger); @property (nonatomic, readonly, copy) NSString *sql; + (instancetype)from:(NSString *)t; @end
@implementation Q { NSString *_t; NSUInteger _n; } + (instancetype)from:(NSString *)t { Q *q = [self new]; q->_t = t; q->_w = [NSMutableArray array]; return q; } - (Q *(^)(NSString *, id))where { return ^Q *(NSString *k, id v) { [self->_w addObject:[NSString stringWithFormat:@"%@=%@", k, v]]; return self; }; } - (Q *(^)(NSUInteger))limit { return ^(NSUInteger n) { self->_n = n; return self; }; } - (NSString *)sql { NSMutableString *s = [NSMutableString stringWithFormat:@"from %@", _t]; if (_w.count) [s appendFormat:@" where %@", [_w componentsJoinedByString:@" and "]]; if (_n) [s appendFormat:@" limit %lu", (unsigned long)_n]; return s; } @end
int main(void) { @autoreleasepool { printf("%s\n", [Q from:@"t"].where(@"a", @1).where(@"b", @"x").limit(3).sql.UTF8String); printf("%s\n", [Q from:@"u"].sql.UTF8String); } return 0; }
