#import <Foundation/Foundation.h>
int main(int argc, const char *argv[]) { @autoreleasepool {
NSCountedSet *c=[NSCountedSet new]; for(NSString *w in [@"a b a c a" componentsSeparatedByString:@" "]) [c addObject:w]; printf("%lu %lu\n",(unsigned long)[c countForObject:@"a"],(unsigned long)c.count); NSOrderedSet *o=[NSOrderedSet orderedSetWithArray:@[@2,@1,@2]]; printf("%lu %d\n",(unsigned long)o.count,[o[1] intValue]);
} return 0; }
