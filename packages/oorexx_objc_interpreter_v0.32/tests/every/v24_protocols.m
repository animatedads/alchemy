#import <Foundation/Foundation.h>
#import <objc/runtime.h>
@protocol Late, Tag; @protocol Tag <NSObject> @end
@class Q;
@interface Q : NSObject { id<Tag> iv; NSArray<NSCopying> *w; } @property id<Late> d; @property NSArray<Tag> *t; @property NSArray<Q *> *q; @property NSObject<NSCopying, Tag> *n; @property NSMutableDictionary<NSString *, id<Tag>> *m; @property (copy) void (^b)(int); @property Class<Tag> c; @end
@implementation Q @end
int main(void) { unsigned n; objc_property_t *l = class_copyPropertyList([Q class], &n); for (unsigned i = 0; i < n; i++) printf("%s\n", property_getAttributes(l[i])); free(l); Ivar *v = class_copyIvarList([Q class], &n); for (unsigned i = 0; i < n; i++) printf("%s %s\n", ivar_getName(v[i]), ivar_getTypeEncoding(v[i])); free(v); return 0; }
