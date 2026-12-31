#import <Foundation/Foundation.h>
typedef enum : NSUInteger { E1a, E1b } TE1;
typedef enum { E2a, E2b } TE2;
typedef enum : short { E3a, E3b } TE3;
@protocol P4 <NSCopying, NSObject>  @optional @property (nonatomic, copy) void (^p5)(int); @end
@protocol P6 <NSObject> @property (atomic) struct Unseen *p7; @property (atomic, retain) NSError * p8;   @end
@protocol P9 <P6>  @optional @property NSRange p10; @end
@interface C11 : NSObject <P4, P6> { void *v16; CGFloat **v17; __unsafe_unretained NSObject<NSCopying> * v18; __unsafe_unretained NSObject<NSCopying> * v19; } @property (atomic, setter=putp12:) long double p12; @property (readonly) SEL p13; @end
@interface C11 () @property (nonatomic, getter=isp14, weak) NSObject<NSCopying> * p14; @property (nonatomic, retain) id<NSCopying> p15; @end
@implementation C11 @synthesize p13 = _p13; @dynamic p12;
+ (char)m20 { extern void stop(void) __attribute__((noreturn)); stop(); }
- (oneway void)m21 { extern void stop(void) __attribute__((noreturn)); stop(); } @end
@interface C22 : NSObject <P9> { const NSUInteger v28; NSError * v29; const unsigned short v30; } @property (atomic, setter=putp23:) SEL p23; @property (nonatomic, retain) NSMutableArray<NSString *> * p24; @property (atomic, setter=putp25:, strong) NSArray * p25; @property (atomic, strong) NSMutableString * p26; @property struct Unseen *p27; @end
@implementation C22 @dynamic p27;
 @end
@interface C31 : NSObject <P4> { char *v33; signed char v34; } @property (nonatomic, readonly) TE2 p32; @end
@implementation C31 @dynamic p32;
- (unsigned long long *const)m35 { extern void stop(void) __attribute__((noreturn)); stop(); }
+ (const char *)m36 { extern void stop(void) __attribute__((noreturn)); stop(); } @end
const char *e1=@encode(NSNumber *), *e2=@encode(SEL), *e3=@encode(id), *e4=@encode(const short), *e5=@encode(SEL), *e6=@encode(NSMutableArray<NSString *> *), *e7=@encode(NSObject<NSCopying> *), *e8=@encode(signed char **), *e9=@encode(NSNumber *), *e10=@encode(NSObject<NSCopying> *), *e11=@encode(C22);
