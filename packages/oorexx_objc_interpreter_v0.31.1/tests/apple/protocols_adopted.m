#import <Foundation/Foundation.h>
@interface A : NSObject @end
@implementation A @end
int main(void) { @autoreleasepool {
  Protocol *p[] = {@protocol(NSCopying), @protocol(NSMutableCopying), @protocol(NSCoding), @protocol(NSSecureCoding), @protocol(NSObject), @protocol(NSFastEnumeration), @protocol(NSLocking)};
  NSString *n[] = {@"NSObject", @"A", @"NSString", @"NSMutableString", @"NSNumber", @"NSArray", @"NSMutableArray", @"NSDictionary", @"NSSet", @"NSOrderedSet", @"NSCountedSet", @"NSData", @"NSDate", @"NSURL", @"NSUUID", @"NSError", @"NSNull", @"NSIndexSet", @"NSIndexPath", @"NSLocale", @"NSTimeZone", @"NSCalendar", @"NSDateComponents", @"NSCharacterSet", @"NSAttributedString", @"NSSortDescriptor", @"NSPredicate", @"NSValue", @"NSDateFormatter", @"NSNumberFormatter", @"NSException", @"NSNotification", @"NSTimer", @"NSLock", @"NSRecursiveLock", @"NSCondition", @"NSOperation", @"NSThread", @"NSEnumerator", @"NSMapTable", @"NSHashTable", @"NSPointerArray", @"NSURLRequest", @"NSDecimalNumber", @"NSRegularExpression", @"NSProgress", @"NSUserDefaults", @"NSFileManager", @"NSScanner", @"NSBundle", @"NSUndoManager", @"NSCache", @"NSURLComponents", @"NSURLQueryItem", @"NSMeasurement", @"NSUnitLength", @"NSDateInterval", @"NSPersonNameComponents"};
  for (int i = 0; i < 58; i++) { Class c = NSClassFromString(n[i]); if (!c) { printf("%s none\n", n[i].UTF8String); continue; } printf("%s ", n[i].UTF8String); for (int k = 0; k < 7; k++) printf("%d", [c conformsToProtocol:p[k]]); printf("\n"); }
} return 0; }
