#import <Foundation/Foundation.h>
typedef NSNumber * O1;
typedef short Y2;
@protocol P3 <NSCopying, NSObject> @property (nonatomic, weak) NSArray * p4; @property (readonly, getter=isp5, copy) void (^p5)(int); @property (nonatomic, weak) NSMutableString * p6;   @end
@protocol P7  @optional @property (strong) NSDictionary<NSString *, id> * p8; @property (atomic, copy) void (^p9)(int); @end
@interface C10 : NSObject { unsigned char v19; O1 v20; const Y2 **v21; struct Unseen *v22; id v23; } @property (getter=isp11) char p11; @property (unsafe_unretained) NSArray * p12; @property (nonatomic, readonly, copy) NSError * p13; @property (retain) id p14; @property (nonatomic, copy) id<NSCopying> p15; @end
@interface C10 () @property (atomic) char *p16; @property (getter=isp17) SEL p17; @property (copy) NSDate * p18; @end
@implementation C10 
+ (void)m24:(void (^)(int))a0 m25:(long [])a1 m26:(O1)a2  { extern void stop(void) __attribute__((noreturn)); stop(); }
- (oneway void)m27 { extern void stop(void) __attribute__((noreturn)); stop(); } @end
@interface C28 : C10 <P3, P7> { NSMutableString * v34; } @property (unsafe_unretained) id p29; @property Class p30; @end
@interface C28 () @property Y2 *p31; @property (atomic) char * (*p32)(void); @property (nonatomic, readonly) Y2 p33; @end
@implementation C28 @synthesize p33; @synthesize p29 = u_p29;
- (O1)m35 { extern void stop(void) __attribute__((noreturn)); stop(); }
- (BOOL)m36 { extern void stop(void) __attribute__((noreturn)); stop(); } @end
const char *e1=@encode(void (^)(int)), *e2=@encode(int (*)(char *, double)), *e3=@encode(void (^)(void)), *e4=@encode(struct Unseen *), *e5=@encode(SEL), *e6=@encode(void (^)(void)), *e7=@encode(NSString *), *e8=@encode(NSArray *), *e9=@encode(struct Unseen *), *e10=@encode(NSComparisonResult), *e11=@encode(void (*)(int)), *e12=@encode(C10);
