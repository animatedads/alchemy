// expect STREAM_STATE 6
#import <Foundation/Foundation.h>
#import <objc/runtime.h>

int main(void) { @autoreleasepool {
NSInputStream *s = [NSInputStream inputStreamWithData:[NSData data]]; [s open]; [s open];
} return 0; }
