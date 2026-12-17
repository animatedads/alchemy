/* Visibility macro normally supplied by musl's own
 * internal build headers. No code from host libc is linked. */
#define hidden __attribute__((__visibility__("hidden")))
