/* enough of names for clang to write a class for a Mac; nothing here runs */
typedef enum : long { NSOrderedAscending = -1L, NSOrderedSame, NSOrderedDescending } NSComparisonResult; typedef unsigned long NSUInteger; typedef long NSInteger; typedef _Bool BOOL; typedef double CGFloat; typedef double NSTimeInterval;
#define YES ((BOOL)1)
#define NO ((BOOL)0)
#define nil ((id)0)
#define NULL ((void*)0)
#define instancetype instancetype
typedef struct _NSRange { NSUInteger location, length; } NSRange;
typedef struct CGPoint { CGFloat x, y; } CGPoint; typedef struct CGSize { CGFloat width, height; } CGSize; typedef struct CGRect { CGPoint origin; CGSize size; } CGRect;
typedef CGPoint NSPoint; typedef CGSize NSSize; typedef CGRect NSRect; typedef struct _NSZone NSZone;
@class NSString; @protocol NSObject @property (readonly) NSUInteger hash; @property (readonly) Class superclass; @property (readonly, copy) NSString *description; @property (readonly, copy) NSString *debugDescription; @end
@protocol NSCopying - (id)copyWithZone:(NSZone *)z; @end
__attribute__((objc_root_class)) @interface NSObject <NSObject> { Class isa; } + (instancetype)alloc; - (instancetype)init; + (instancetype)new; @end
@interface NSString : NSObject <NSCopying> @end
@interface NSMutableString : NSString @end
@interface NSNumber : NSObject <NSCopying> @end
@interface NSDate : NSObject <NSCopying> @end
@interface NSData : NSObject <NSCopying> @end
@interface NSError : NSObject <NSCopying> @end
@interface NSArray<__covariant T> : NSObject <NSCopying> @end
@interface NSMutableArray<T> : NSArray<T> @end
@interface NSDictionary<K, V> : NSObject <NSCopying> @end
@interface NSMutableDictionary<K, V> : NSDictionary<K, V> @end
@interface NSSet<T> : NSObject <NSCopying> @end
