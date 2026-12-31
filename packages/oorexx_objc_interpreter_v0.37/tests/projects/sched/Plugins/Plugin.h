#import "../Core/Task.h"
@protocol Plugin <NSObject> - (void)willRun:(Task *)t; @optional - (BOOL)allows:(Task *)t; @end
#define PLUGIN(cls) @interface cls : NSObject <Plugin> @end __attribute__((constructor)) static void register_##cls(void) { PluginRegister(#cls); } @implementation cls
#ifdef __cplusplus
extern "C" {
#endif
void PluginRegister(const char *name); NSArray<id<Plugin>> *PluginsLoaded(void);
#ifdef __cplusplus
}
#endif
