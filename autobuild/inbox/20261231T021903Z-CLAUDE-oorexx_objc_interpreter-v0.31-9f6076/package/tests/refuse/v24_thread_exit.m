// expect THREAD_EXIT 4 arc
#import <Foundation/Foundation.h>
#include <dispatch/dispatch.h>
int main(void) { dispatch_sync(dispatch_get_global_queue(0, 0), ^{ }); dispatch_async(dispatch_get_global_queue(0, 0), ^{ [NSThread exit]; }); usleep(10); return 0; }
