#import <Foundation/Foundation.h>
int main(int argc, const char *argv[]) { @autoreleasepool {
NSArray *a=@[@1,@2,@3,@4]; for(NSNumber *n in [a reverseObjectEnumerator]) printf("%d",[n intValue]); [a enumerateObjectsWithOptions:NSEnumerationReverse usingBlock:^(id o,NSUInteger i,BOOL *s){ printf("-%lu",(unsigned long)i); if(i==2) *s=YES; }]; printf("\n%s\n",[[[a subarrayWithRange:NSMakeRange(1,2)] componentsJoinedByString:@"."] UTF8String]); NSArray *b=[a arrayByAddingObject:@5]; printf("%d %lu\n",[b.lastObject intValue],(unsigned long)[b indexOfObject:@9]==NSNotFound);
} return 0; }
