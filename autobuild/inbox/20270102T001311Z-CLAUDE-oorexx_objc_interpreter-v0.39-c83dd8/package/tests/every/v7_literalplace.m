#import <Foundation/Foundation.h>
static void f(int n,...){ va_list a; va_start(a,n); printf("%c\n",va_arg(a,int)); va_end(a); }
int main(){ const char*p="*"; char*e; strtod(p,&e); printf("%d %c\n",e==p,*p); printf("%c\n",*p?*p:'$'); f(1,*p?*p:'$'); int k=*p?*p:'$'; printf("%d\n",k);
 @autoreleasepool{ puts([[NSString stringWithFormat:@"%c",*p?*p:'$'] UTF8String]); @try{ [NSException raise:@"S" format:@"u '%c'",*p?*p:'$']; }@catch(NSException*x){ puts(x.reason.UTF8String);} @try{ if(e==p) [NSException raise:@"S" format:@"u '%c'",*p?*p:'$']; p=e; }@catch(NSException*x){ puts(x.reason.UTF8String);} } return 0; }
