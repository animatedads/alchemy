// NSURLCache and NSCachedURLResponse
#import <Foundation/Foundation.h>
static void P(id x) { printf("%s\n", x ? [[x description] UTF8String] : "(nil)"); }
int main(void) { @autoreleasepool {
  NSURLCache *c = [[NSURLCache alloc] initWithMemoryCapacity:20 diskCapacity:0 diskPath:nil]; NSURLRequest *(^q)(NSString *) = ^(NSString *s) { return [NSURLRequest requestWithURL:[NSURL URLWithString:s]]; };
  NSURL *u = [NSURL URLWithString:@"http://a.b/1"]; NSURLResponse *r = [[NSURLResponse alloc] initWithURL:u MIMEType:@"text/plain" expectedContentLength:5 textEncodingName:@"utf-8"];
  NSCachedURLResponse *k = [[NSCachedURLResponse alloc] initWithResponse:r data:[@"hello" dataUsingEncoding:NSUTF8StringEncoding]];
  printf("%d %lu %d\n", [k response] == r, (unsigned long)[[k data] length], (int)[k storagePolicy]); P([k userInfo]);
  P([c cachedResponseForRequest:q(@"http://a.b/1")]); [c storeCachedResponse:k forRequest:q(@"http://a.b/1")];
  NSCachedURLResponse *g = [c cachedResponseForRequest:q(@"http://a.b/1")]; printf("%d %lu\n", g != nil, (unsigned long)[c currentMemoryUsage]); P([[NSString alloc] initWithData:[g data] encoding:NSUTF8StringEncoding]); printf("%d\n", [c cachedResponseForRequest:q(@"http://a.b/2")] == nil);
  NSCachedURLResponse *no = [[NSCachedURLResponse alloc] initWithResponse:r data:[NSData data] userInfo:@{@"a": @1} storagePolicy:NSURLCacheStorageNotAllowed]; [c storeCachedResponse:no forRequest:q(@"http://a.b/3")]; printf("%d %lu\n", [c cachedResponseForRequest:q(@"http://a.b/3")] == nil, (unsigned long)[[no userInfo] count]);
  [c removeCachedResponseForRequest:q(@"http://a.b/1")]; printf("%d\n", [c cachedResponseForRequest:q(@"http://a.b/1")] == nil); [c storeCachedResponse:k forRequest:q(@"http://a.b/1")]; [c removeAllCachedResponses]; printf("%d %lu\n", [c cachedResponseForRequest:q(@"http://a.b/1")] == nil, (unsigned long)[c memoryCapacity]);
  printf("%d\n", [NSURLCache sharedURLCache] == [NSURLCache sharedURLCache]); [NSURLCache setSharedURLCache:c]; printf("%d\n", [NSURLCache sharedURLCache] == c);
} return 0; }
