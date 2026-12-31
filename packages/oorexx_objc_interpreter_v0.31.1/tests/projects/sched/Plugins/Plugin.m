#import "Plugin.h"
#import <objc/runtime.h>
#import <dispatch/dispatch.h>
static struct entry { const char *name; struct entry *next; } *first;
void PluginRegister(const char *n) { struct entry *e = malloc(sizeof(struct entry)), **p = &first; while (*p && strcmp((*p)->name, n) < 0) p = &(*p)->next; *e = (struct entry){ n, *p }; *p = e; }
NSArray<id<Plugin>> *PluginsLoaded(void) { static NSArray *all; static dispatch_once_t once; dispatch_once(&once, ^{ NSMutableArray *a = [NSMutableArray new]; for (struct entry *e = first, *n; e; e = n) { n = e->next; Class c = objc_getClass(e->name); if (class_conformsToProtocol(c, @protocol(Plugin))) [a addObject:[[c alloc] init]]; free(e); } first = NULL; all = [a copy]; }); return all; }
