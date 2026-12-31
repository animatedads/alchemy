#import <Foundation/Foundation.h>
@interface Grid:NSObject -(id)objectAtIndexedSubscript:(NSUInteger)i; -(void)setObject:(id)o atIndexedSubscript:(NSUInteger)i; -(id)objectForKeyedSubscript:(id)k; -(void)setObject:(id)o forKeyedSubscript:(id<NSCopying>)k; @end
@implementation Grid{ NSMutableDictionary *d; } -(instancetype)init{ if(self=[super init]) d=[NSMutableDictionary new]; return self; }
-(id)objectAtIndexedSubscript:(NSUInteger)i{ return d[@(i)]?:@"-"; } -(void)setObject:(id)o atIndexedSubscript:(NSUInteger)i{ d[@(i)]=o; }
-(id)objectForKeyedSubscript:(id)k{ return d[k]; } -(void)setObject:(id)o forKeyedSubscript:(id<NSCopying>)k{ d[k]=[o uppercaseString]; } @end
int main(){ @autoreleasepool{ Grid *g=[Grid new]; g[3]=@"x"; g[@"k"]=@"word"; printf("%s %s %s\n",[g[3] UTF8String],[g[1] UTF8String],[g[@"k"] UTF8String]); } return 0; }
