#import <Foundation/Foundation.h>
int main(void) { @autoreleasepool {
 NSArray *p=@[@"(a",@"a)",@"[a",@"*a",@"a{2",@"a{3,1}",@"\\",@"[b-a]",@"(?<n>a)",@"a++",@"a|",@""];
 for (NSString *s in p) { NSError *e=nil; NSRegularExpression *r=[NSRegularExpression regularExpressionWithPattern:s options:0 error:&e]; printf("%s %d %d\n",s.UTF8String,r==nil,e!=nil); if(e) printf("%s %ld\n",e.domain.UTF8String,(long)e.code); }
 NSError *e=nil; id j=[NSJSONSerialization JSONObjectWithData:[@"{oops" dataUsingEncoding:4] options:0 error:&e]; printf("%d %d %s %ld\n",j==nil,e!=nil,e.domain.UTF8String,(long)e.code);
} return 0; }
