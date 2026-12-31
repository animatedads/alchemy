#import <Foundation/Foundation.h>
@class M; typedef void(^Act)(M*); 
@interface M:NSObject @property(nonatomic,copy) NSString*st; @property(nonatomic,strong) NSDictionary<NSString*,NSDictionary<NSString*,Act>*>*tab; -(void)send:(NSString*)e; @end
@implementation M @synthesize st=_state; -(void)setSt:(NSString*)s{ if([s isEqualToString:_state])return; printf("%s->%s\n",_state?_state.UTF8String:"nil",s.UTF8String); _state=[s copy]; } -(void)send:(NSString*)e{ Act a=self.tab[self.st][e]; if(a) a(self); else printf("ignored %s\n",e.UTF8String); } @end
int main(){ @autoreleasepool{ M*m=[[M alloc] init]; m.st=@"idle"; m.tab=@{@"idle":@{@"go":^(M*x){ x.st=@"run"; }},@"run":@{@"stop":^(M*x){ x.st=@"idle"; },@"go":^(M*x){ x.st=@"run"; puts("again"); }}}; for(NSString*e in @[@"stop",@"go",@"go",@"stop"])[m send:e]; } return 0; }
