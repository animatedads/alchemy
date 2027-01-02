#import "LRU.h"
#import "LRUNode.h"
@implementation LRU { NSMutableDictionary<id, LRUNode *> *_map; LRUNode *_head; __weak LRUNode *_tail; NSUInteger _cap; }
- (instancetype)initWithCapacity:(NSUInteger)n { NSParameterAssert(n > 0); if ((self = [super init])) { _cap = n; _map = [NSMutableDictionary dictionaryWithCapacity:n]; } return self; }
- (NSUInteger)count { return _map.count; }
- (void)unlink:(LRUNode *)n { LRUNode *p = n->prev, *q = n->next; if (p) p->next = q; else _head = q; if (q) q->prev = p; else _tail = p; n->prev = nil; n->next = nil; }
- (void)front:(LRUNode *)n { n->next = _head; if (_head) _head->prev = n; _head = n; if (!_tail) _tail = n; }
- (id)objectForKeyedSubscript:(id)key { LRUNode *n = _map[key]; if (!n) return nil; if (n != _head) { [self unlink:n]; [self front:n]; } return n->value; }
- (void)setObject:(id)obj forKeyedSubscript:(id<NSCopying>)key {
  LRUNode *n = _map[key];
  if (!obj) { if (n) { [self unlink:n]; [_map removeObjectForKey:key]; } return; }
  if (n) { n->value = obj; (void)self[key]; return; }
  if (_map.count == _cap) { LRUNode *t = _tail; [self unlink:t]; [_map removeObjectForKey:t->key]; if (_evicted) _evicted(t->key, t->value); }
  n = [LRUNode new]; n->key = key; n->value = obj; _map[key] = n; [self front:n];
}
- (NSString *)description { return [NSString stringWithFormat:@"{%@}", _head]; }
@end
