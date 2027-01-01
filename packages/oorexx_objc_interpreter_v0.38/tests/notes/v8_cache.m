// expect CACHE_FULL 4
#import <Foundation/Foundation.h>
int main(){ @autoreleasepool{ NSCache*c=[NSCache new]; c.countLimit=1; [c setObject:@1 forKey:@1];
[c setObject:@2 forKey:@2]; } return 0; }
