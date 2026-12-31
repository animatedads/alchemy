#import <Foundation/Foundation.h>
#import <objc/runtime.h>
@interface Lz:NSObject @property(copy) NSString*title; @end
static id get(id s,SEL c){ return @"lazy"; }
@implementation Lz @dynamic title; +(BOOL)resolveInstanceMethod:(SEL)s{ printf("resolve %s\n",sel_getName(s)); if(sel_isEqual(s,@selector(title))){ class_addMethod(self,s,(IMP)get,"@@:"); return YES; } return [super resolveInstanceMethod:s]; } @end
int main(){ @autoreleasepool{ Lz*l=[Lz new]; puts(l.title.UTF8String); puts(l.title.UTF8String); @try{ l.title=@"x"; }@catch(NSException*e){ puts("no setter"); } } return 0; }
