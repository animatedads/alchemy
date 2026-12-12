#ifndef WIRE_RANGE_BOUNDS_H
#define WIRE_RANGE_BOUNDS_H
#include <stddef.h>
#include <stdint.h>
/* Projection arithmetic only: never fetch or infer a replacement source window. */
static inline size_t wire_range_available(uint64_t total,uint64_t start,size_t requested){
 if(start>=total)return 0;
 return requested>total-start?(size_t)(total-start):requested;
}
static inline size_t wire_range_page(uint64_t total,size_t resident_limit){
 return resident_limit>total?(size_t)total:resident_limit;
}
#endif
