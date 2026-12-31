#import <Foundation/Foundation.h>
int main(void) { @autoreleasepool {
  NSMutableString *m = [NSMutableString string]; for (int i = 0; i < 9; i++) [m appendString:@"0123456789"]; NSData *d = [m dataUsingEncoding:NSUTF8StringEncoding];
  NSString *a = [d base64EncodedStringWithOptions:NSDataBase64Encoding64CharacterLineLength | NSDataBase64EncodingEndLineWithLineFeed], *b = [d base64EncodedStringWithOptions:NSDataBase64Encoding76CharacterLineLength];
  printf("%s\n%lu %lu\n", a.UTF8String, a.length, b.length); NSData *back = [[NSData alloc] initWithBase64EncodedString:b options:NSDataBase64DecodingIgnoreUnknownCharacters]; printf("%d %d\n", [back isEqualToData:d], [[NSData alloc] initWithBase64EncodedString:b options:0] == nil);
  NSRange r = NSRangeFromString(@"{12, 5}"), q = NSRangeFromString(@"7"), z = NSRangeFromString(@""); printf("%lu %lu %lu %lu %lu\n", r.location, r.length, q.location, q.length, z.location);
  NSNotification *n1 = [NSNotification notificationWithName:@"N" object:m], *n2 = [NSNotification notificationWithName:@"N" object:m], *n3 = [NSNotification notificationWithName:@"O" object:m]; printf("%d %d\n", [n1 isEqual:n2], [n1 isEqual:n3]);
  NSError *e = [NSError errorWithDomain:@"D" code:3 userInfo:nil]; printf("%d\n", [e copy] == e);
} return 0; }
