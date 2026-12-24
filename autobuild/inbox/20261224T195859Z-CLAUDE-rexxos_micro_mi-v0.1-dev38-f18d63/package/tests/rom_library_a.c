// No external calls, no writable globals. State is caller-owned.
__attribute__((visibility("default"))) unsigned long umi_sum(unsigned long a,unsigned long b){return a+b;}
__attribute__((visibility("default"))) unsigned long umi_accumulate(unsigned long *state,unsigned long v){*state+=v;return *state;}
/* ROM library emits through explicit caller-provided console callback. */
__attribute__((visibility("default"))) int umi_console_a(int (*sink)(void *,int,const char *,__SIZE_TYPE__),void *ctx){return sink(ctx,1,"A\0B",3);}
/* A closed library can receive the native runtime's bounded formatted console ABI. */
__attribute__((visibility("default"))) int umi_format_a(int (*emit)(int,const char *,...),unsigned long n){return emit(1,"A %lu %s",n,"ok");}
