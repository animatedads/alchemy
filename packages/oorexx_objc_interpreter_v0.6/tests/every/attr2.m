#import <Foundation/Foundation.h>
int main(int argc, const char *argv[]) { @autoreleasepool {
NSDictionary *d=[NSDictionary dictionaryWithObjects:@[@1,@2] forKeys:@[@"x",@"y"]]; NSArray *k=[d keysSortedByValueUsingComparator:^(id a,id b){ return [b compare:a]; }]; printf("%s\n",[k[0] UTF8String]); NSArray *o=[d objectsForKeys:@[@"x",@"q"] notFoundMarker:[NSNull null]]; printf("%lu\n",(unsigned long)o.count); NSMutableDictionary *m=[d mutableCopy]; [m removeObjectsForKeys:@[@"x"]]; [m setDictionary:@{@"r":@1}]; printf("%lu\n",(unsigned long)m.count);
} return 0; }
