#import <Foundation/Foundation.h>
int main(int argc, const char *argv[]) { @autoreleasepool {
typedef NS_ENUM(NSInteger, Kind) { KindA, KindB=5, KindC }; typedef NS_OPTIONS(NSUInteger, Opt) { OptA=1<<0, OptB=1<<1 }; Kind k=KindC; Opt o=OptA|OptB; switch(k){ case KindA: break; case KindC: printf("C %ld\n",(long)k); break; default: break; } printf("%lu\n",(unsigned long)(o&OptB));
} return 0; }
