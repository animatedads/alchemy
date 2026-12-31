#import <Foundation/Foundation.h>
#import <objc/runtime.h>
#include <ctype.h>
#include <math.h>
typedef NS_ENUM(NSInteger,Kind){ KindIn=1, KindOut }; extern NSString*const BankErrorDomain; NSString*const BankErrorDomain=@"bank";
@protocol Ledger<NSObject> @required -(BOOL)post:(NSDecimalNumber*)a kind:(Kind)k error:(NSError**)e; @optional -(void)closed; @end
@interface Acc:NSObject<Ledger,NSCopying> @property(nonatomic,copy,readonly) NSString*name; @property(nonatomic,strong,readonly) NSDecimalNumber*balance; -(instancetype)initWithName:(NSString*)n NS_DESIGNATED_INITIALIZER; -(instancetype)init NS_UNAVAILABLE; @end
@implementation Acc{ NSMutableArray<NSDictionary*>*_log; }
-(instancetype)initWithName:(NSString*)n{ if(self=[super init]){ _name=[n copy]; _balance=[NSDecimalNumber zero]; _log=[NSMutableArray array]; } return self; }
-(BOOL)post:(NSDecimalNumber*)a kind:(Kind)k error:(NSError*__autoreleasing*)e{ NSDecimalNumber*n=k==KindIn?[_balance decimalNumberByAdding:a]:[_balance decimalNumberBySubtracting:a]; if([n compare:[NSDecimalNumber zero]]==NSOrderedAscending){ if(e) *e=[NSError errorWithDomain:BankErrorDomain code:7 userInfo:@{NSLocalizedDescriptionKey:[NSString stringWithFormat:@"%@ is short by %@",_name,[[NSDecimalNumber zero] decimalNumberBySubtracting:n]]}]; return NO; } _balance=n; [_log addObject:@{@"k":@(k),@"a":a}]; return YES; }
-(id)copyWithZone:(NSZone*)z{ Acc*c=[[Acc alloc] initWithName:_name]; c->_balance=_balance; c->_log=[_log mutableCopy]; return c; }
-(NSString*)description{ return [NSString stringWithFormat:@"<%@ %@ %lu>",_name,_balance,(unsigned long)_log.count]; } @end
int main(){ @autoreleasepool{ Acc*a=[[Acc alloc] initWithName:@"Ann"]; NSError*e; [a post:[NSDecimalNumber decimalNumberWithString:@"10.10"] kind:KindIn error:&e]; Acc*b=[a copy]; if(![a post:[NSDecimalNumber decimalNumberWithString:@"20.05"] kind:KindOut error:&e]) printf("%s %ld\n",e.localizedDescription.UTF8String,(long)e.code); [b post:[NSDecimalNumber decimalNumberWithString:@"0.10"] kind:KindOut error:NULL]; printf("%s %s %d\n",a.description.UTF8String,b.description.UTF8String,[a respondsToSelector:@selector(closed)]); } return 0; }
