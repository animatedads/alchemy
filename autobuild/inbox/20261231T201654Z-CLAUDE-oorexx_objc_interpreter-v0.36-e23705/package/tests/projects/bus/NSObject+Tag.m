#import "NSObject+Tag.h"
#import <objc/runtime.h>
static char TagKey;
@implementation NSObject (Tag)
- (id)tag { return objc_getAssociatedObject(self, &TagKey); }
- (void)setTag:(id)t { objc_setAssociatedObject(self, &TagKey, t, OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
@end
