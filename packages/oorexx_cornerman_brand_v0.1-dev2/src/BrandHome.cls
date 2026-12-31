/* BrandHome.cls - the one Brand service of an MI, for the plugin's surface class.  Architecture: Tom Dyer.  Code: Claude (Fable 5.2), 29 December 2026. */
::requires "BrandService.cls"
::class BrandHome public
::method service class guarded; expose service; if \var("service") then do; here = filespec("location", .context~package~name)~strip("T", "/"); service = .BrandService~new(.BrandPluginStore~new, here~left(here~lastPos("/") - 1)); end; return service
