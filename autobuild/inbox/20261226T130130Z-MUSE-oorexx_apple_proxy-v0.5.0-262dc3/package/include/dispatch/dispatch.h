/* Proxy Apple API - GCD declarations for clang syntax checking.
   A subset, written by Muse, not Apple headers. No implementation:
   the surface is for checking, dispatch itself is NOT_HERE. */
#ifndef PROXY_DISPATCH_H
#define PROXY_DISPATCH_H

typedef struct dispatch_queue_s *dispatch_queue_t;
typedef struct dispatch_group_s *dispatch_group_t;
typedef struct dispatch_semaphore_s *dispatch_semaphore_t;
typedef const struct dispatch_queue_attr_s *dispatch_queue_attr_t;
typedef void (^dispatch_block_t)(void);
typedef unsigned long long dispatch_time_t;
typedef long dispatch_once_t;

enum {
    DISPATCH_QUEUE_PRIORITY_HIGH = 2,
    DISPATCH_QUEUE_PRIORITY_DEFAULT = 0,
    DISPATCH_QUEUE_PRIORITY_LOW = -2,
    DISPATCH_QUEUE_PRIORITY_BACKGROUND = -32768
};
#define DISPATCH_TIME_NOW ((dispatch_time_t)0)
#define DISPATCH_TIME_FOREVER ((dispatch_time_t)-1)
#define DISPATCH_QUEUE_SERIAL ((dispatch_queue_attr_t)0)
#define NSEC_PER_SEC 1000000000ULL

dispatch_queue_t dispatch_get_main_queue(void);
dispatch_queue_t dispatch_get_global_queue(long identifier,
                                           unsigned long flags);
dispatch_queue_t dispatch_queue_create(const char *label,
                                       dispatch_queue_attr_t attr);
void dispatch_async(dispatch_queue_t queue, dispatch_block_t block);
void dispatch_sync(dispatch_queue_t queue, dispatch_block_t block);
void dispatch_after(dispatch_time_t when, dispatch_queue_t queue,
                    dispatch_block_t block);
void dispatch_once(dispatch_once_t *predicate, dispatch_block_t block);
dispatch_semaphore_t dispatch_semaphore_create(long value);
long dispatch_semaphore_wait(dispatch_semaphore_t semaphore,
                             dispatch_time_t timeout);
long dispatch_semaphore_signal(dispatch_semaphore_t semaphore);
dispatch_group_t dispatch_group_create(void);
void dispatch_group_async(dispatch_group_t group, dispatch_queue_t queue,
                          dispatch_block_t block);
long dispatch_group_wait(dispatch_group_t group, dispatch_time_t timeout);
void dispatch_group_notify(dispatch_group_t group, dispatch_queue_t queue,
                           dispatch_block_t block);
dispatch_time_t dispatch_time(dispatch_time_t when, long long delta);

#endif
