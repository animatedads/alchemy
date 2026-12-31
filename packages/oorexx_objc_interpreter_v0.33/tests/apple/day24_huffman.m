#import <Foundation/Foundation.h>
#include <stdbool.h>
#include <string.h>
#include <stdlib.h>
#include <assert.h>
// Huffman coder + LZ77 + base64, bits by hand
typedef struct node { unsigned weight; int symbol; struct node *child[2]; struct node *next; } node_t;
static node_t *push(node_t *list, node_t *n) { node_t **p = &list; while (*p && ((*p)->weight < n->weight || ((*p)->weight == n->weight && (*p)->symbol <= n->symbol))) p = &(*p)->next; n->next = *p; *p = n; return list; }
static node_t *mk(unsigned w, int s, node_t *a, node_t *b) { node_t *n = calloc(1, sizeof *n); assert(n); *n = (node_t){ .weight = w, .symbol = s, .child = { a, b } }; return n; }
static void drop(node_t *n) { if (!n) return; drop(n->child[0]); drop(n->child[1]); free(n); }
@interface BitWriter : NSObject { @package NSMutableData *_d; uint8_t _cur; int _n; } - (void)put:(NSString *)bits; - (NSData *)finish; @end
@implementation BitWriter
- (id)init { if (self = [super init]) _d = [NSMutableData new]; return self; }
- (void)put:(NSString *)bits { for (NSUInteger i = 0; i < bits.length; i++) { _cur = (uint8_t)(_cur << 1 | ([bits characterAtIndex:i] == '1')); if (++_n == 8) { [_d appendBytes:&_cur length:1]; _cur = 0; _n = 0; } } }
- (NSData *)finish { if (_n) { _cur <<= 8 - _n; [_d appendBytes:&_cur length:1]; } return _d; }
@end
static void walk(node_t *n, NSString *prefix, NSMutableDictionary *codes) { if (!n->child[0]) { codes[@(n->symbol)] = prefix.length ? prefix : @"0"; return; } walk(n->child[0], [prefix stringByAppendingString:@"0"], codes); walk(n->child[1], [prefix stringByAppendingString:@"1"], codes); }
static NSString *b64(NSData *d) { static const char t[] = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"; const unsigned char *p = d.bytes; NSUInteger n = d.length; NSMutableString *s = [NSMutableString stringWithCapacity:n * 4 / 3 + 4]; for (NSUInteger i = 0; i < n; i += 3) { unsigned v = (unsigned)p[i] << 16 | (i + 1 < n ? p[i + 1] << 8 : 0) | (i + 2 < n ? p[i + 2] : 0); char o[5] = { t[v >> 18 & 63], t[v >> 12 & 63], i + 1 < n ? t[v >> 6 & 63] : '=', i + 2 < n ? t[v & 63] : '=', 0 }; [s appendFormat:@"%s", o]; } return s; }
static size_t lz(const char *in, size_t n, unsigned char *out, size_t cap) { size_t o = 0; for (size_t i = 0; i < n;) { size_t best = 0, dist = 0; for (size_t j = i > 255 ? i - 255 : 0; j < i; j++) { size_t k = 0; while (i + k < n && in[j + k] == in[i + k] && k < 255) k++; if (k > best) best = k, dist = i - j; } if (o + 3 > cap) return 0; if (best > 3) { out[o++] = 0xFF; out[o++] = (unsigned char)dist; out[o++] = (unsigned char)best; i += best; } else out[o++] = (unsigned char)in[i++]; } return o; }
static size_t unlz(const unsigned char *in, size_t n, char *out) { size_t o = 0; for (size_t i = 0; i < n; i++) { if (in[i] == 0xFF) { size_t d = in[i + 1], l = in[i + 2]; for (; l--; o++) out[o] = out[o - d]; i += 2; } else out[o++] = (char)in[i]; } out[o] = 0; return o; }
int main(void) { @autoreleasepool {
  const char *text = "abracadabra, abracadabra! she sells sea shells"; size_t len = strlen(text); unsigned freq[256] = { 0 }; for (const char *c = text; *c; ++c) freq[(unsigned char)*c]++;
  node_t *list = NULL; for (int i = 0; i < 256; i++) if (freq[i]) list = push(list, mk(freq[i], i, NULL, NULL)); int id = 256; while (list->next) { node_t *a = list, *b = a->next; list = b->next; a->next = b->next = NULL; list = push(list, mk(a->weight + b->weight, id++, a, b)); }
  NSMutableDictionary *codes = [NSMutableDictionary new]; walk(list, @"", codes); BitWriter *w = [BitWriter new]; for (size_t i = 0; i < len; i++) [w put:codes[@(text[i])]]; NSData *packed = [w finish]; printf("%zu -> %lu\n%s\n", len, (unsigned long)packed.length, b64(packed).UTF8String); printf("%d\n", [b64(packed) isEqualToString:[packed base64EncodedStringWithOptions:0]]);
  char back[128]; size_t o = 0; const uint8_t *p = packed.bytes; node_t *n = list; for (size_t bit = 0; o < len; bit++) { n = n->child[p[bit / 8] >> (7 - bit % 8) & 1]; if (!n->child[0]) { back[o++] = (char)n->symbol; n = list; } } back[o] = '\0'; printf("%s %d\n", back, strcmp(back, text)); drop(list);
  unsigned char z[256]; size_t zn = lz(text, len, z, sizeof z); char u[256]; size_t un = unlz(z, zn, u); printf("%zu %zu %s\n", zn, un, strcmp(u, text) ? "bad" : "ok");
} return 0; }
