#import <Foundation/Foundation.h>
static NSString*const Dom=@"my.dom"; enum{ENeg=1,EBig};
@interface S:NSObject +(BOOL)root:(double)x into:(double*)o error:(NSError**)e; @end
@implementation S +(BOOL)root:(double)x into:(double*)o error:(NSError**)e{ if(x<0){ if(e)*e=[NSError errorWithDomain:Dom code:ENeg userInfo:@{NSLocalizedDescriptionKey:@"negative"}]; return NO; } *o=sqrt(x); return YES; } @end
int main(){ @autoreleasepool{ double r=0; NSError*e=nil; if([S root:2 into:&r error:&e]) printf("%.4f %d\n",r,e==nil); if(![S root:-1 into:&r error:&e]) printf("%s %ld %s\n",e.domain.UTF8String,(long)e.code,e.localizedDescription.UTF8String); [S root:-1 into:&r error:NULL]; } return 0; }
