#import <Foundation/Foundation.h>
int main(int argc, const char *argv[]) { @autoreleasepool {
NSMutableDictionary<NSString*,NSMutableArray<NSNumber*>*> *g=[NSMutableDictionary new]; for(NSString *w in @[@"a",@"bb",@"cc"]) { NSString *k=[NSString stringWithFormat:@"%lu",(unsigned long)w.length]; if(!g[k]) g[k]=[NSMutableArray new]; [g[k] addObject:@(w.length)]; } NSArray *ks=[g.allKeys sortedArrayUsingSelector:@selector(compare:)]; for(NSString *k in ks) printf("%s %lu\n",[k UTF8String],(unsigned long)g[k].count); [g enumerateKeysAndObjectsUsingBlock:^(NSString *k,NSMutableArray *v,BOOL *stop){ if([k isEqual:@"9"]) *stop=YES; }];
} return 0; }
