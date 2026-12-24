#import <Foundation/Foundation.h>
int main(int argc, const char *argv[]) { @autoreleasepool {
NSFileHandle *h=[NSFileHandle fileHandleWithStandardInput]; NSData *d=[h readDataToEndOfFile]; NSString *s=[[NSString alloc] initWithData:d encoding:NSUTF8StringEncoding]; NSArray *l=[s componentsSeparatedByString:@"\n"]; NSLog(@"%lu lines, first %@",(unsigned long)l.count,l[0]); printf("%lu %s\n",(unsigned long)l.count,[l[0] UTF8String]);
} return 0; }
