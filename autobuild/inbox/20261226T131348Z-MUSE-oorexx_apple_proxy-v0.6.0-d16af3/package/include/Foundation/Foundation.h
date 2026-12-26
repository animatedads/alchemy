/* Proxy Apple API - Foundation declarations for clang syntax
   checking on Linux. A subset, written by Muse, not Apple headers:
   a clean compile here means the selectors exist in the proxy
   surface, not that a Mac will behave identically. */
#ifndef PROXY_FOUNDATION_H
#define PROXY_FOUNDATION_H

#include <objc/objc.h>
#include <objc/runtime.h>

typedef long NSInteger;
typedef unsigned long NSUInteger;
typedef double CGFloat;
typedef double NSTimeInterval;
typedef NSInteger NSComparisonResult;
typedef NSUInteger NSStringEncoding;

enum {
    NSOrderedAscending = -1,
    NSOrderedSame = 0,
    NSOrderedDescending = 1
};
enum {
    NSASCIIStringEncoding = 1,
    NSUTF8StringEncoding = 4
};
#define NSNotFound ((NSInteger)9223372036854775807L)

typedef struct {
    NSUInteger location;
    NSUInteger length;
} NSRange;
typedef struct {
    CGFloat x;
    CGFloat y;
} NSPoint;
typedef struct {
    CGFloat width;
    CGFloat height;
} NSSize;
typedef struct {
    NSPoint origin;
    NSSize size;
} NSRect;

static inline NSRange NSMakeRange(NSUInteger location, NSUInteger length) {
    NSRange range; range.location = location; range.length = length;
    return range;
}
static inline NSPoint NSMakePoint(CGFloat x, CGFloat y) {
    NSPoint point; point.x = x; point.y = y; return point;
}
static inline NSSize NSMakeSize(CGFloat width, CGFloat height) {
    NSSize size; size.width = width; size.height = height; return size;
}
static inline NSRect NSMakeRect(CGFloat x, CGFloat y, CGFloat width,
                                CGFloat height) {
    NSRect rect; rect.origin.x = x; rect.origin.y = y;
    rect.size.width = width; rect.size.height = height; return rect;
}

@class NSString, NSArray, NSDictionary, NSSet, NSData, NSDate, NSError,
    NSURL, NSCharacterSet, NSIndexSet, NSBundle, NSValue;

@protocol NSObject
- (BOOL)isEqual:(id)object;
- (NSUInteger)hash;
- (NSString *)description;
- (BOOL)respondsToSelector:(SEL)selector;
- (BOOL)conformsToProtocol:(Protocol *)protocol;
@end

@protocol NSCopying
- (id)copyWithZone:(void *)zone;
@end

@protocol NSMutableCopying
- (id)mutableCopyWithZone:(void *)zone;
@end

@interface NSObject <NSObject>
+ (id)alloc;
+ (id)new;
+ (Class)class;
+ (Class)superclass;
+ (BOOL)instancesRespondToSelector:(SEL)selector;
+ (BOOL)respondsToSelector:(SEL)selector;
+ (BOOL)isSubclassOfClass:(Class)aClass;
+ (void)initialize;
+ (void)load;
- (id)init;
- (NSString *)description;
- (NSString *)debugDescription;
- (NSUInteger)hash;
- (BOOL)isEqual:(id)object;
- (Class)class;
- (Class)superclass;
- (BOOL)respondsToSelector:(SEL)selector;
- (BOOL)conformsToProtocol:(Protocol *)protocol;
- (BOOL)isKindOfClass:(Class)aClass;
- (BOOL)isMemberOfClass:(Class)aClass;
- (BOOL)isProxy;
- (id)performSelector:(SEL)selector;
- (id)performSelector:(SEL)selector withObject:(id)object;
- (id)performSelector:(SEL)selector withObject:(id)object1
           withObject:(id)object2;
- (id)copy;
- (id)mutableCopy;
- (id)retain;
- (void)release;
- (id)autorelease;
- (void)dealloc;
- (NSUInteger)retainCount;
- (void)doesNotRecognizeSelector:(SEL)selector;
- (id)valueForKey:(NSString *)key;
- (void)setValue:(id)value forKey:(NSString *)key;
@end

@interface NSProxy <NSObject>
+ (id)alloc;
- (id)init;
- (void)forwardInvocation:(id)invocation;
- (id)methodSignatureForSelector:(SEL)selector;
- (BOOL)isProxy;
@end

@interface Protocol : NSObject
- (NSString *)name;
- (BOOL)conformsToProtocol:(Protocol *)protocol;
@end

@interface NSString : NSObject <NSCopying, NSMutableCopying>
+ (id)string;
+ (id)stringWithString:(NSString *)string;
+ (id)stringWithFormat:(NSString *)format, ...;
+ (id)stringWithUTF8String:(const char *)bytes;
- (id)initWithString:(NSString *)string;
- (id)initWithFormat:(NSString *)format, ...;
- (id)initWithUTF8String:(const char *)bytes;
- (NSUInteger)length;
- (unsigned short)characterAtIndex:(NSUInteger)index;
- (NSString *)substringFromIndex:(NSUInteger)index;
- (NSString *)substringToIndex:(NSUInteger)index;
- (NSString *)substringWithRange:(NSRange)range;
- (NSString *)stringByAppendingString:(NSString *)string;
- (NSString *)stringByAppendingFormat:(NSString *)format, ...;
- (BOOL)isEqualToString:(NSString *)string;
- (BOOL)hasPrefix:(NSString *)string;
- (BOOL)hasSuffix:(NSString *)string;
- (BOOL)containsString:(NSString *)string;
- (NSString *)uppercaseString;
- (NSString *)lowercaseString;
- (NSString *)capitalizedString;
- (int)intValue;
- (NSInteger)integerValue;
- (double)doubleValue;
- (BOOL)boolValue;
- (const char *)UTF8String;
- (NSArray *)componentsSeparatedByString:(NSString *)separator;
- (NSString *)stringByReplacingOccurrencesOfString:(NSString *)target
                                        withString:(NSString *)replacement;
- (NSRange)rangeOfString:(NSString *)string;
- (NSComparisonResult)compare:(NSString *)string;
- (NSComparisonResult)caseInsensitiveCompare:(NSString *)string;
- (NSData *)dataUsingEncoding:(NSStringEncoding)encoding;
- (NSString *)stringByTrimmingCharactersInSet:(NSCharacterSet *)set;
- (NSString *)pathExtension;
- (NSString *)lastPathComponent;
- (NSString *)stringByAppendingPathComponent:(NSString *)component;
- (NSString *)stringByDeletingLastPathComponent;
@end

@interface NSMutableString : NSString
+ (id)stringWithCapacity:(NSUInteger)capacity;
- (id)initWithCapacity:(NSUInteger)capacity;
- (void)appendString:(NSString *)string;
- (void)appendFormat:(NSString *)format, ...;
- (void)setString:(NSString *)string;
- (void)insertString:(NSString *)string atIndex:(NSUInteger)index;
- (void)deleteCharactersInRange:(NSRange)range;
- (void)replaceCharactersInRange:(NSRange)range
                      withString:(NSString *)string;
@end

@interface NSNumber : NSObject <NSCopying>
+ (id)numberWithInt:(int)value;
+ (id)numberWithInteger:(NSInteger)value;
+ (id)numberWithUnsignedInteger:(NSUInteger)value;
+ (id)numberWithDouble:(double)value;
+ (id)numberWithFloat:(float)value;
+ (id)numberWithBool:(BOOL)value;
+ (id)numberWithLong:(long)value;
- (int)intValue;
- (NSInteger)integerValue;
- (NSUInteger)unsignedIntegerValue;
- (long)longValue;
- (double)doubleValue;
- (float)floatValue;
- (BOOL)boolValue;
- (NSString *)stringValue;
- (NSComparisonResult)compare:(NSNumber *)number;
- (BOOL)isEqualToNumber:(NSNumber *)number;
@end

@interface NSArray : NSObject <NSCopying, NSMutableCopying>
+ (id)array;
+ (id)arrayWithObject:(id)object;
+ (id)arrayWithObjects:(id)firstObject, ...;
+ (id)arrayWithArray:(NSArray *)array;
- (id)initWithObjects:(id)firstObject, ...;
- (id)initWithArray:(NSArray *)array;
- (NSUInteger)count;
- (id)objectAtIndex:(NSUInteger)index;
- (id)firstObject;
- (id)lastObject;
- (BOOL)containsObject:(id)object;
- (NSUInteger)indexOfObject:(id)object;
- (NSString *)componentsJoinedByString:(NSString *)separator;
- (NSArray *)subarrayWithRange:(NSRange)range;
- (BOOL)isEqualToArray:(NSArray *)array;
- (void)enumerateObjectsUsingBlock:(void (^)(id object, NSUInteger index,
                                             BOOL *stop))block;
@end

@interface NSMutableArray : NSArray
+ (id)arrayWithCapacity:(NSUInteger)capacity;
- (id)initWithCapacity:(NSUInteger)capacity;
- (void)addObject:(id)object;
- (void)insertObject:(id)object atIndex:(NSUInteger)index;
- (void)removeObjectAtIndex:(NSUInteger)index;
- (void)removeLastObject;
- (void)removeAllObjects;
- (void)removeObject:(id)object;
- (void)replaceObjectAtIndex:(NSUInteger)index withObject:(id)object;
@end

@interface NSDictionary : NSObject <NSCopying, NSMutableCopying>
+ (id)dictionary;
+ (id)dictionaryWithObject:(id)object forKey:(id)key;
+ (id)dictionaryWithObjects:(NSArray *)objects forKeys:(NSArray *)keys;
- (id)initWithObjects:(NSArray *)objects forKeys:(NSArray *)keys;
- (NSUInteger)count;
- (id)objectForKey:(id)key;
- (NSArray *)allKeys;
- (NSArray *)allValues;
@end

@interface NSMutableDictionary : NSDictionary
+ (id)dictionaryWithCapacity:(NSUInteger)capacity;
- (id)initWithCapacity:(NSUInteger)capacity;
- (void)setObject:(id)object forKey:(id)key;
- (void)removeObjectForKey:(id)key;
- (void)removeAllObjects;
@end

@interface NSSet : NSObject <NSCopying, NSMutableCopying>
+ (id)set;
+ (id)setWithArray:(NSArray *)array;
+ (id)setWithObject:(id)object;
- (id)initWithArray:(NSArray *)array;
- (NSUInteger)count;
- (BOOL)containsObject:(id)object;
- (NSArray *)allObjects;
- (id)anyObject;
@end

@interface NSMutableSet : NSSet
+ (id)setWithCapacity:(NSUInteger)capacity;
- (void)addObject:(id)object;
- (void)removeObject:(id)object;
- (void)removeAllObjects;
@end

@interface NSData : NSObject <NSCopying, NSMutableCopying>
+ (id)data;
+ (id)dataWithBytes:(const void *)bytes length:(NSUInteger)length;
+ (id)dataWithContentsOfFile:(NSString *)path;
- (id)initWithBytes:(const void *)bytes length:(NSUInteger)length;
- (NSUInteger)length;
- (const void *)bytes;
- (BOOL)isEqualToData:(NSData *)data;
- (NSData *)subdataWithRange:(NSRange)range;
- (BOOL)writeToFile:(NSString *)path atomically:(BOOL)useAuxiliaryFile;
@end

@interface NSMutableData : NSData
+ (id)dataWithCapacity:(NSUInteger)capacity;
- (void)appendData:(NSData *)data;
- (void)appendBytes:(const void *)bytes length:(NSUInteger)length;
- (void)setLength:(NSUInteger)length;
@end

@interface NSDate : NSObject <NSCopying>
+ (id)date;
+ (id)dateWithTimeIntervalSince1970:(NSTimeInterval)seconds;
+ (id)dateWithTimeIntervalSinceNow:(NSTimeInterval)seconds;
+ (id)distantPast;
+ (id)distantFuture;
- (id)initWithTimeIntervalSince1970:(NSTimeInterval)seconds;
- (NSTimeInterval)timeIntervalSince1970;
- (NSTimeInterval)timeIntervalSinceReferenceDate;
- (NSTimeInterval)timeIntervalSinceDate:(NSDate *)date;
- (NSTimeInterval)timeIntervalSinceNow;
- (NSDate *)dateByAddingTimeInterval:(NSTimeInterval)seconds;
- (NSDate *)earlierDate:(NSDate *)date;
- (NSDate *)laterDate:(NSDate *)date;
- (NSComparisonResult)compare:(NSDate *)date;
- (BOOL)isEqualToDate:(NSDate *)date;
@end

@interface NSValue : NSObject
+ (id)valueWithPoint:(NSPoint)point;
+ (id)valueWithSize:(NSSize)size;
+ (id)valueWithRect:(NSRect)rect;
+ (id)valueWithRange:(NSRange)range;
- (NSPoint)pointValue;
- (NSSize)sizeValue;
- (NSRect)rectValue;
- (NSRange)rangeValue;
@end

@interface NSError : NSObject
+ (id)errorWithDomain:(NSString *)domain code:(NSInteger)code
             userInfo:(NSDictionary *)userInfo;
- (id)initWithDomain:(NSString *)domain code:(NSInteger)code
            userInfo:(NSDictionary *)userInfo;
- (NSString *)domain;
- (NSInteger)code;
- (NSDictionary *)userInfo;
- (NSString *)localizedDescription;
@end

@interface NSException : NSObject
+ (id)exceptionWithName:(NSString *)name reason:(NSString *)reason
               userInfo:(NSDictionary *)userInfo;
- (id)initWithName:(NSString *)name reason:(NSString *)reason
          userInfo:(NSDictionary *)userInfo;
- (NSString *)name;
- (NSString *)reason;
- (NSDictionary *)userInfo;
- (void)raise;
@end

@interface NSURL : NSObject <NSCopying>
+ (id)URLWithString:(NSString *)string;
+ (id)fileURLWithPath:(NSString *)path;
- (id)initWithString:(NSString *)string;
- (NSString *)absoluteString;
- (NSString *)scheme;
- (NSString *)host;
- (NSString *)path;
- (NSString *)lastPathComponent;
- (NSString *)pathExtension;
- (NSURL *)URLByAppendingPathComponent:(NSString *)component;
- (BOOL)isFileURL;
@end

@interface NSCharacterSet : NSObject
+ (id)whitespaceCharacterSet;
+ (id)whitespaceAndNewlineCharacterSet;
+ (id)decimalDigitCharacterSet;
+ (id)letterCharacterSet;
+ (id)alphanumericCharacterSet;
- (BOOL)characterIsMember:(unsigned short)character;
- (NSCharacterSet *)invertedSet;
@end

@interface NSMutableCharacterSet : NSCharacterSet
- (void)addCharactersInString:(NSString *)string;
- (void)removeCharactersInString:(NSString *)string;
@end

@interface NSIndexSet : NSObject
+ (id)indexSet;
+ (id)indexSetWithIndex:(NSUInteger)index;
- (id)initWithIndex:(NSUInteger)index;
- (NSUInteger)count;
- (BOOL)containsIndex:(NSUInteger)index;
- (NSUInteger)firstIndex;
- (NSUInteger)lastIndex;
@end

@interface NSAutoreleasePool : NSObject
+ (void)addObject:(id)object;
- (void)drain;
@end

@interface NSBundle : NSObject
+ (id)mainBundle;
+ (id)bundleWithPath:(NSString *)path;
- (NSString *)bundlePath;
- (NSString *)resourcePath;
- (NSString *)bundleIdentifier;
- (NSString *)pathForResource:(NSString *)name ofType:(NSString *)extension;
@end

@interface NSFileManager : NSObject
+ (id)defaultManager;
- (BOOL)fileExistsAtPath:(NSString *)path;
- (BOOL)createDirectoryAtPath:(NSString *)path
    withIntermediateDirectories:(BOOL)createIntermediates
                     attributes:(NSDictionary *)attributes
                          error:(NSError **)error;
- (BOOL)removeItemAtPath:(NSString *)path error:(NSError **)error;
- (NSArray *)contentsOfDirectoryAtPath:(NSString *)path
                                 error:(NSError **)error;
- (NSString *)currentDirectoryPath;
@end

@interface NSNotification : NSObject
- (id)initWithName:(NSString *)name object:(id)object
          userInfo:(NSDictionary *)userInfo;
- (NSString *)name;
- (id)object;
- (NSDictionary *)userInfo;
@end

@interface NSNotificationCenter : NSObject
+ (id)defaultCenter;
- (void)addObserver:(id)observer selector:(SEL)selector
               name:(NSString *)name object:(id)object;
- (void)removeObserver:(id)observer;
- (void)postNotificationName:(NSString *)name object:(id)object;
- (void)postNotification:(NSNotification *)notification;
@end

@interface NSTimer : NSObject
+ (id)scheduledTimerWithTimeInterval:(NSTimeInterval)interval
                              target:(id)target selector:(SEL)selector
                            userInfo:(id)userInfo repeats:(BOOL)repeats;
+ (id)timerWithTimeInterval:(NSTimeInterval)interval target:(id)target
                   selector:(SEL)selector userInfo:(id)userInfo
                    repeats:(BOOL)repeats;
- (void)fire;
- (void)invalidate;
- (BOOL)isValid;
- (NSTimeInterval)timeInterval;
- (id)userInfo;
@end

typedef NSUInteger NSCalendarUnit;
enum {
    NSCalendarUnitEra = 2, NSCalendarUnitYear = 4,
    NSCalendarUnitMonth = 8, NSCalendarUnitDay = 16,
    NSCalendarUnitHour = 32, NSCalendarUnitMinute = 64,
    NSCalendarUnitSecond = 128, NSCalendarUnitWeekday = 512
};
typedef NSUInteger NSDateFormatterStyle;
enum {
    NSDateFormatterNoStyle = 0, NSDateFormatterShortStyle = 1,
    NSDateFormatterMediumStyle = 2, NSDateFormatterLongStyle = 3,
    NSDateFormatterFullStyle = 4
};
typedef NSUInteger NSNumberFormatterStyle;
enum {
    NSNumberFormatterNoStyle = 0, NSNumberFormatterDecimalStyle = 1,
    NSNumberFormatterCurrencyStyle = 2, NSNumberFormatterPercentStyle = 3,
    NSNumberFormatterScientificStyle = 4,
    NSNumberFormatterSpellOutStyle = 5
};
typedef NSUInteger NSJSONReadingOptions;
enum {
    NSJSONReadingMutableContainers = 1,
    NSJSONReadingMutableLeaves = 2,
    NSJSONReadingAllowFragments = 4
};
typedef NSUInteger NSJSONWritingOptions;
enum {
    NSJSONWritingPrettyPrinted = 1,
    NSJSONWritingSortedKeys = 2
};
typedef NSUInteger NSRegularExpressionOptions;
enum {
    NSRegularExpressionCaseInsensitive = 1,
    NSRegularExpressionAllowCommentsAndWhitespace = 2,
    NSRegularExpressionIgnoreMetacharacters = 4,
    NSRegularExpressionDotMatchesLineSeparators = 8,
    NSRegularExpressionAnchorsMatchLines = 16
};

@class NSTimeZone, NSLocale, NSDateComponents;

@interface NSTimeZone : NSObject
+ (id)timeZoneWithName:(NSString *)name;
+ (id)timeZoneWithAbbreviation:(NSString *)abbreviation;
+ (id)localTimeZone;
+ (id)systemTimeZone;
+ (id)defaultTimeZone;
- (id)initWithName:(NSString *)name;
- (NSString *)name;
- (NSInteger)secondsFromGMT;
- (NSString *)abbreviation;
@end

@interface NSLocale : NSObject
+ (id)currentLocale;
+ (id)systemLocale;
+ (id)localeWithLocaleIdentifier:(NSString *)identifier;
- (id)initWithLocaleIdentifier:(NSString *)identifier;
- (NSString *)localeIdentifier;
@end

@interface NSDateComponents : NSObject
- (void)setYear:(NSInteger)value;
- (NSInteger)year;
- (void)setMonth:(NSInteger)value;
- (NSInteger)month;
- (void)setDay:(NSInteger)value;
- (NSInteger)day;
- (void)setHour:(NSInteger)value;
- (NSInteger)hour;
- (void)setMinute:(NSInteger)value;
- (NSInteger)minute;
- (void)setSecond:(NSInteger)value;
- (NSInteger)second;
- (void)setWeekday:(NSInteger)value;
- (NSInteger)weekday;
@end

@interface NSCalendar : NSObject
+ (id)currentCalendar;
+ (id)calendarWithIdentifier:(NSString *)identifier;
- (id)initWithCalendarIdentifier:(NSString *)identifier;
- (NSString *)calendarIdentifier;
- (NSDateComponents *)components:(NSCalendarUnit)units fromDate:(NSDate *)date;
- (NSInteger)component:(NSCalendarUnit)unit fromDate:(NSDate *)date;
- (NSDate *)dateFromComponents:(NSDateComponents *)components;
- (NSDate *)dateByAddingUnit:(NSCalendarUnit)unit value:(NSInteger)value
                      toDate:(NSDate *)date options:(NSUInteger)options;
- (BOOL)isDateInToday:(NSDate *)date;
@end

@interface NSDateFormatter : NSObject
- (void)setDateFormat:(NSString *)format;
- (NSString *)dateFormat;
- (void)setDateStyle:(NSDateFormatterStyle)style;
- (NSDateFormatterStyle)dateStyle;
- (void)setTimeStyle:(NSDateFormatterStyle)style;
- (NSDateFormatterStyle)timeStyle;
- (NSString *)stringFromDate:(NSDate *)date;
- (NSDate *)dateFromString:(NSString *)string;
@end

@interface NSNumberFormatter : NSObject
- (void)setNumberStyle:(NSNumberFormatterStyle)style;
- (NSNumberFormatterStyle)numberStyle;
- (void)setMinimumFractionDigits:(NSUInteger)digits;
- (void)setMaximumFractionDigits:(NSUInteger)digits;
- (NSString *)stringFromNumber:(NSNumber *)number;
- (NSNumber *)numberFromString:(NSString *)string;
@end

@interface NSPredicate : NSObject
+ (id)predicateWithFormat:(NSString *)format;
+ (id)predicateWithValue:(BOOL)value;
- (NSString *)predicateFormat;
- (BOOL)evaluateWithObject:(id)object;
@end

@interface NSTextCheckingResult : NSObject
- (NSRange)range;
- (NSUInteger)numberOfRanges;
@end

@interface NSRegularExpression : NSObject
+ (id)regularExpressionWithPattern:(NSString *)pattern
                           options:(NSRegularExpressionOptions)options
                             error:(NSError **)error;
- (id)initWithPattern:(NSString *)pattern
              options:(NSRegularExpressionOptions)options
                error:(NSError **)error;
- (NSString *)pattern;
- (NSUInteger)numberOfMatchesInString:(NSString *)string
                              options:(NSUInteger)options
                                range:(NSRange)range;
- (NSTextCheckingResult *)firstMatchInString:(NSString *)string
                                     options:(NSUInteger)options
                                       range:(NSRange)range;
- (NSRange)rangeOfFirstMatchInString:(NSString *)string
                             options:(NSUInteger)options
                               range:(NSRange)range;
@end

@interface NSJSONSerialization : NSObject
+ (id)JSONObjectWithData:(NSData *)data
                 options:(NSJSONReadingOptions)options
                   error:(NSError **)error;
+ (NSData *)dataWithJSONObject:(id)object
                       options:(NSJSONWritingOptions)options
                         error:(NSError **)error;
+ (BOOL)isValidJSONObject:(id)object;
@end

@interface NSNull : NSObject
+ (id)null;
@end


@protocol NSCoding
- (void)encodeWithCoder:(id)coder;
- (id)initWithCoder:(id)coder;
@end

@interface NSMethodSignature : NSObject
+ (id)signatureWithObjCTypes:(const char *)types;
- (NSUInteger)numberOfArguments;
- (const char *)getArgumentTypeAtIndex:(NSUInteger)index;
- (const char *)methodReturnType;
@end

@interface NSInvocation : NSObject
+ (id)invocationWithMethodSignature:(NSMethodSignature *)signature;
- (NSMethodSignature *)methodSignature;
- (void)setTarget:(id)target;
- (id)target;
- (void)setSelector:(SEL)selector;
- (SEL)selector;
- (void)setArgument:(void *)argument atIndex:(NSInteger)index;
- (void)getArgument:(void *)buffer atIndex:(NSInteger)index;
- (void)retainArguments;
- (BOOL)argumentsRetained;
- (void)invoke;
- (void)invokeWithTarget:(id)target;
- (void)getReturnValue:(void *)buffer;
- (void)setReturnValue:(void *)value;
@end

@interface NSOperation : NSObject
- (void)start;
- (void)main;
- (void)cancel;
- (BOOL)isCancelled;
- (BOOL)isExecuting;
- (BOOL)isFinished;
- (BOOL)isReady;
- (void)addDependency:(NSOperation *)operation;
- (NSArray *)dependencies;
- (void)setName:(NSString *)name;
- (NSString *)name;
@end

@interface NSBlockOperation : NSOperation
+ (id)blockOperationWithBlock:(void (^)(void))block;
- (void)addExecutionBlock:(void (^)(void))block;
@end

@interface NSOperationQueue : NSObject
+ (id)mainQueue;
+ (id)currentQueue;
- (void)addOperation:(NSOperation *)operation;
- (void)addOperations:(NSArray *)operations
    waitUntilFinished:(BOOL)wait;
- (void)addOperationWithBlock:(void (^)(void))block;
- (NSArray *)operations;
- (NSUInteger)operationCount;
- (void)setMaxConcurrentOperationCount:(NSInteger)count;
- (NSInteger)maxConcurrentOperationCount;
- (void)setSuspended:(BOOL)suspended;
- (BOOL)isSuspended;
- (void)cancelAllOperations;
- (void)waitUntilAllOperationsAreFinished;
- (void)setName:(NSString *)name;
- (NSString *)name;
@end

@interface NSCoder : NSObject
- (void)encodeObject:(id)object forKey:(NSString *)key;
- (id)decodeObjectForKey:(NSString *)key;
- (void)encodeInt:(NSInteger)value forKey:(NSString *)key;
- (NSInteger)decodeIntForKey:(NSString *)key;
- (void)encodeBool:(BOOL)value forKey:(NSString *)key;
- (BOOL)decodeBoolForKey:(NSString *)key;
- (BOOL)containsValueForKey:(NSString *)key;
- (BOOL)allowsKeyedCoding;
@end

@interface NSKeyedArchiver : NSCoder
+ (NSData *)archivedDataWithRootObject:(id)object
               requiringSecureCoding:(BOOL)secure
                                 error:(NSError **)error;
+ (NSData *)archivedDataWithRootObject:(id)object;
@end

@interface NSKeyedUnarchiver : NSCoder
+ (id)unarchivedObjectOfClass:(Class)class fromData:(NSData *)data
                        error:(NSError **)error;
+ (id)unarchiveObjectWithData:(NSData *)data;
@end


@interface NSUUID : NSObject
+ (id)UUID;
- (id)initWithUUIDString:(NSString *)string;
- (NSString *)UUIDString;
@end

@interface NSCountedSet : NSMutableSet
- (id)initWithArray:(NSArray *)array;
- (NSUInteger)countForObject:(id)object;
@end

@interface NSMutableIndexSet : NSIndexSet
- (void)addIndex:(NSUInteger)index;
- (void)removeIndex:(NSUInteger)index;
- (void)addIndexesInRange:(NSRange)range;
@end

@interface NSOrderedSet : NSObject
+ (id)orderedSetWithArray:(NSArray *)array;
- (id)initWithArray:(NSArray *)array;
- (NSUInteger)count;
- (id)objectAtIndex:(NSUInteger)index;
- (id)firstObject;
- (id)lastObject;
- (BOOL)containsObject:(id)object;
- (NSUInteger)indexOfObject:(id)object;
- (NSArray *)array;
- (NSSet *)set;
@end

@interface NSMutableOrderedSet : NSOrderedSet
- (void)addObject:(id)object;
- (void)insertObject:(id)object atIndex:(NSUInteger)index;
- (void)removeObjectAtIndex:(NSUInteger)index;
- (void)removeObject:(id)object;
@end

@interface NSDecimalNumber : NSNumber
+ (id)decimalNumberWithString:(NSString *)string;
- (NSDecimalNumber *)decimalNumberByAdding:(NSDecimalNumber *)number;
- (NSDecimalNumber *)decimalNumberBySubtracting:(NSDecimalNumber *)number;
- (NSDecimalNumber *)decimalNumberByMultiplyingBy:(NSDecimalNumber *)number;
- (NSDecimalNumber *)decimalNumberByDividingBy:(NSDecimalNumber *)number;
- (NSString *)stringValue;
@end

@interface NSURLQueryItem : NSObject
+ (id)queryItemWithName:(NSString *)name value:(NSString *)value;
- (id)initWithName:(NSString *)name value:(NSString *)value;
- (NSString *)name;
- (NSString *)value;
@end

@interface NSURLComponents : NSObject
+ (id)componentsWithString:(NSString *)string;
- (id)initWithString:(NSString *)string;
- (NSString *)scheme;
- (void)setScheme:(NSString *)scheme;
- (NSString *)host;
- (void)setHost:(NSString *)host;
- (NSString *)path;
- (void)setPath:(NSString *)path;
- (NSString *)query;
- (void)setQuery:(NSString *)query;
- (NSArray *)queryItems;
- (NSString *)string;
- (NSURL *)URL;
@end

@interface NSAttributedString : NSObject
- (id)initWithString:(NSString *)string;
- (id)initWithString:(NSString *)string
          attributes:(NSDictionary *)attributes;
- (NSString *)string;
- (NSUInteger)length;
@end

@interface NSMutableAttributedString : NSAttributedString
- (void)addAttribute:(NSString *)name value:(id)value
               range:(NSRange)range;
- (void)appendAttributedString:(NSAttributedString *)string;
@end

@interface NSThread : NSObject
+ (id)currentThread;
+ (BOOL)isMainThread;
- (BOOL)isMainThread;
+ (void)sleepForTimeInterval:(NSTimeInterval)interval;
- (void)setName:(NSString *)name;
- (NSString *)name;
- (BOOL)isExecuting;
- (BOOL)isFinished;
- (BOOL)isCancelled;
@end

@interface NSLock : NSObject
- (void)lock;
- (void)unlock;
- (BOOL)tryLock;
- (void)setName:(NSString *)name;
- (NSString *)name;
@end

@interface NSRecursiveLock : NSLock
@end

@interface NSRunLoop : NSObject
+ (id)currentRunLoop;
+ (id)mainRunLoop;
- (void)run;
- (void)runUntilDate:(NSDate *)date;
- (void)addTimer:(NSTimer *)timer forMode:(NSString *)mode;
@end


void NSLog(NSString *format, ...);
NSString *NSStringFromClass(Class aClass);
Class NSClassFromString(NSString *name);
NSString *NSStringFromSelector(SEL selector);
SEL NSSelectorFromString(NSString *name);

#endif
