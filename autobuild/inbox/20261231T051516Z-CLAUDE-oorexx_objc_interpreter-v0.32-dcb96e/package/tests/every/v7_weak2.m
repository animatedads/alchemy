#import <Foundation/Foundation.h>
@interface Par:NSObject @property(strong) NSMutableArray*kids; @end @interface Kid:NSObject @property(weak) Par*par; @end @implementation Kid -(void)dealloc{ puts("~kid"); } @end
@implementation Par -(id)init{ if((self=[super init])) _kids=[NSMutableArray new]; return self; } -(Kid*)make{ Kid*k=[Kid new]; k.par=self; [_kids addObject:k]; return k; } -(void)dealloc{ puts("~par"); } @end
int main(){ Kid*k; @autoreleasepool{ Par*p=[Par new]; k=[p make]; [p make]; printf("%d %lu\n",k.par==p,(unsigned long)p.kids.count); } printf("%d\n",k.par==nil); k=nil; puts("end"); return 0; }
