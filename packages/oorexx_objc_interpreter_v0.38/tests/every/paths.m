#import <Foundation/Foundation.h>
int main(int argc, const char *argv[]) { @autoreleasepool {
NSString *f=@"/usr/local/a.tar.gz"; printf("%s %s %s %s\n",[f.lastPathComponent UTF8String],[f.pathExtension UTF8String],[[f stringByDeletingLastPathComponent] UTF8String],[[f stringByAppendingPathComponent:@"x"] UTF8String]); printf("%s\n",[[[f lastPathComponent] stringByDeletingPathExtension] UTF8String]); printf("%lu\n",(unsigned long)[f pathComponents].count);
} return 0; }
