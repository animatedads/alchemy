#define EVENT_INIT(e, t, v) (memset(&(e), 0, sizeof(struct event)), (e).type = (t), (e).value = (v))
#define SIZE_OF(x) sizeof(x)
