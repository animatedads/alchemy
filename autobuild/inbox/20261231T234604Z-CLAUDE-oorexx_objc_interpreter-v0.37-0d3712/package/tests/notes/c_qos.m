// expect QOS 6
#import <Foundation/Foundation.h>
#import <objc/runtime.h>

int main(void) { @autoreleasepool {
dispatch_async(dispatch_get_global_queue(QOS_CLASS_BACKGROUND, 0), ^{ }); qos_class_self();
} return 0; }
