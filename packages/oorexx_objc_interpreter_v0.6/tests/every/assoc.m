#import <Foundation/Foundation.h>
#import <objc/runtime.h>
@interface NSObject (Tag) @property (nonatomic, copy) NSString *tag; @end static char key; @implementation NSObject (Tag) - (void)setTag:(NSString *)t { objc_setAssociatedObject(self, &key, t, OBJC_ASSOCIATION_COPY_NONATOMIC); } - (NSString *)tag { return objc_getAssociatedObject(self, &key); } @end
int main() { @autoreleasepool { NSObject *o = [NSObject new]; o.tag = @"T"; printf("%s %d\n", o.tag.UTF8String, [NSObject new].tag == nil); printf("%s\n", class_getName([NSObject class])); } return 0; }