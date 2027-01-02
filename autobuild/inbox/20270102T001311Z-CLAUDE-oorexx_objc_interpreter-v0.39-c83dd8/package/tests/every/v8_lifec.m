#import <Foundation/Foundation.h>
@interface R:NSObject @property(copy) NSString*n; -(void)job:(id)x; @end @implementation R -(void)job:(id)x{ printf("%s %s\n",self.n.UTF8String,[x description].UTF8String); } -(void)dealloc{ printf("~%s\n",_n.UTF8String); } @end
static R*mk(NSString*n){ R*r=[R new]; r.n=n; return r; }
int main(){ @autoreleasepool{
 { NSCache*c=[NSCache new]; [c setObject:mk(@"c1") forKey:@1]; [c setObject:mk(@"c2") forKey:@1]; [c removeAllObjects]; puts("cache"); }
 { NSMapTable*m=[NSMapTable strongToStrongObjectsMapTable]; [m setObject:mk(@"m1") forKey:@"k"]; [m removeObjectForKey:@"k"]; [m setObject:mk(@"m2") forKey:@"k"]; } puts("map");
 { NSHashTable*h=[NSHashTable hashTableWithOptions:NSHashTableStrongMemory]; [h addObject:mk(@"h1")]; } puts("hash");
 @autoreleasepool{ NSTimer*t=[NSTimer scheduledTimerWithTimeInterval:0.01 target:mk(@"t1") selector:@selector(job:) userInfo:nil repeats:YES]; [t invalidate]; } puts("timer");
 @autoreleasepool{ NSMutableAttributedString*a=[[NSMutableAttributedString alloc] initWithString:@"abc"]; [a addAttribute:@"k" value:mk(@"a1") range:NSMakeRange(0,2)]; puts("attr"); }
 @autoreleasepool{ NSOperationQueue*q=[NSOperationQueue new]; R*o=mk(@"o1"); [q addOperationWithBlock:^{ [o job:@"in"]; }]; [q waitUntilAllOperationsAreFinished]; } puts("ops");
 @autoreleasepool{ [mk(@"p1") performSelector:@selector(job:) withObject:@"later" afterDelay:0]; [[NSRunLoop currentRunLoop] runUntilDate:[NSDate dateWithTimeIntervalSinceNow:0.02]]; } puts("end");
} return 0; }
