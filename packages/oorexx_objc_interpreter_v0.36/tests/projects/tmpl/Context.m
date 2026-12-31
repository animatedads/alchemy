#import "Context.h"
@implementation Context
+ (id)contextWithDictionary:(NSDictionary *)d { Context *c = [[[self alloc] init] autorelease]; [c push:d]; return c; }
- (id)init { if (self = [super init]) frames = [NSMutableArray new]; return self; } - (void)dealloc { [frames release]; [super dealloc]; }
- (void)push:(NSDictionary *)d { [frames addObject:d]; } - (void)pop { [frames removeLastObject]; }
- (id)valueAt:(NSString *)path { NSArray *p = [path componentsSeparatedByString:@"."]; NSString *head = [p objectAtIndex:0]; id v = nil; for (NSDictionary *d in [frames reverseObjectEnumerator]) if ((v = [d objectForKey:head])) break; for (NSUInteger i = 1; v && i < [p count]; i++) { NSString *k = [p objectAtIndex:i]; if ([v isKindOfClass:[NSArray class]] && [k rangeOfCharacterFromSet:[[NSCharacterSet decimalDigitCharacterSet] invertedSet]].length == 0) v = (NSUInteger)[k intValue] < [v count] ? [v objectAtIndex:[k intValue]] : nil; else @try { v = [v valueForKeyPath:[k isEqual:@"size"] ? @"@count" : k]; } @catch (NSException *e) { v = [e name]; } } return v; }
- (id)filter_upper:(id)v { return [[v description] uppercaseString]; }
- (id)filter_escape:(id)v { NSMutableString *s = [[[v description] mutableCopy] autorelease]; NSString *from[] = { @"&", @"<", @">", @"\"" }, *to[] = { @"&amp;", @"&lt;", @"&gt;", @"&quot;" }; for (int i = 0; i < 4; i++) [s replaceOccurrencesOfString:from[i] withString:to[i] options:NSLiteralSearch range:NSMakeRange(0, [s length])]; return s; }
- (id)filter_money:(id)v { return [NSString stringWithFormat:@"%.2f", [v doubleValue]]; }
@end
