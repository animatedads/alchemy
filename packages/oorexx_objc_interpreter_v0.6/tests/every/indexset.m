#import <Foundation/Foundation.h>
int main(int argc, const char *argv[]) { @autoreleasepool {
NSMutableIndexSet *s=[NSMutableIndexSet indexSet]; [s addIndex:3]; [s addIndexesInRange:NSMakeRange(5,3)]; printf("%lu %d %lu\n",(unsigned long)s.count,[s containsIndex:6],(unsigned long)s.firstIndex); [s enumerateIndexesUsingBlock:^(NSUInteger i,BOOL *stop){ printf("%lu ",(unsigned long)i); }];
} return 0; }
