# gen_gcd.py SEED -- random C with blocks and GCD, racy or not. Architecture: Tom Dyer. Code: Claude (Opus 5.6).
import random,sys
R=random.Random(int(sys.argv[1])*131); o=['#ifdef __OBJC__','#import <Foundation/Foundation.h>','#else','#include <stdio.h>','#endif','#include <dispatch/dispatch.h>','int main() {']
o.append('  dispatch_queue_t g = dispatch_get_global_queue(0, 0), s = dispatch_queue_create("s", DISPATCH_QUEUE_SERIAL), t = dispatch_queue_create("t", DISPATCH_QUEUE_SERIAL), c = dispatch_queue_create("c", DISPATCH_QUEUE_CONCURRENT);')
o.append('  dispatch_group_t gr = dispatch_group_create(); dispatch_semaphore_t m = dispatch_semaphore_create(1);')
o.append('  '+' '.join(f'__block int v{i} = {i};' for i in range(4)))
def use(v):
    return R.choice([f'v{v} += {R.randint(1,9)};', f'v{v} = v{v} + 1;', f'int k = v{v}; (void)k;'])
lock=R.random()<.5
for _ in range(R.randint(3,7)):
    v=R.randrange(4); b=use(v); r=R.random()
    if lock and R.random()<.5: b=f'dispatch_semaphore_wait(m, DISPATCH_TIME_FOREVER); {b} dispatch_semaphore_signal(m);'
    q=R.choice('gsstc')
    if r<.5: o.append(f'  dispatch_group_async(gr, {q}, ^{{ {b} }});')
    elif r<.62: o.append(f'  dispatch_sync({q}, ^{{ {b} }});')
    elif r<.72: o.append('  dispatch_group_wait(gr, DISPATCH_TIME_FOREVER);')
    elif r<.8: o.append(f'  dispatch_group_enter(gr); dispatch_barrier_async(c, ^{{ {b} dispatch_group_leave(gr); }});')
    elif r<.9: o.append(f'  {{ {b} }}')
    else: o.append(f'  dispatch_group_async(gr, {q}, ^{{ {b} dispatch_group_async(gr, {R.choice("gst")}, ^{{ {use(R.randrange(4))} }}); }});')
o.append('  dispatch_group_wait(gr, DISPATCH_TIME_FOREVER);'); o.append('  printf("%d %d %d %d\\n", v0, v1, v2, v3); return 0; }'); print('\n'.join(o))
