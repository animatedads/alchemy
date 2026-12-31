#import <Foundation/Foundation.h>
#import <objc/runtime.h>
@interface K : NSObject { int iv; }
@property int p;
+ (void)cm;
@end
@implementation K
+ (void)cm {}
@end
int main(void) { printf("%d %d %s %d %d %d ", class_isMetaClass(Nil), class_getSuperclass(Nil) == Nil, class_getName(Nil), class_getInstanceVariable(Nil, "iv") == NULL, class_getVersion(Nil), class_respondsToSelector(Nil, @selector(description)));
printf("%d %d %d %d %d %d\n", class_getClassMethod(Nil, @selector(cm)) == NULL, class_getInstanceMethod(Nil, @selector(p)) == NULL, class_getProperty(Nil, "p") == NULL, class_conformsToProtocol(Nil, @protocol(NSObject)), class_getInstanceVariable([K class], NULL) == NULL, class_respondsToSelector([K class], 0));
printf("%d %d %d\n", class_getClassMethod([K class], @selector(cm)) != NULL, class_getProperty([K class], "p") != NULL, class_isMetaClass(object_getClass([K class]))); return 0; }
