#ifndef WIRE_REXX_EVENT_BRIDGE_HPP
#define WIRE_REXX_EVENT_BRIDGE_HPP
#include <oorexxapi.h>
#include "wire_renderer.h"
/* Call synchronously on the ooRexx-owning renderer thread while the native
 * event and the rendered view are current. The application may enqueue the
 * returned Rexx event, never the borrowed C event pointer. resident_count
 * comes from the source window's declared count, not a native row ordinal.
 * The renderer must not call across an expired RexxThreadContext. */
RexxObjectPtr wire_capture_rexx_event(RexxThreadContext *rx, RexxObjectPtr port,
                                      const WireNativeEvent *event, size_t resident_count);
#endif
