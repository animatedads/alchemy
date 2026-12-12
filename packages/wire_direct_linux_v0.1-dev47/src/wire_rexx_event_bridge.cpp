#include "wire_rexx_event_bridge.hpp"
#include <cstring>

RexxObjectPtr wire_capture_rexx_event(RexxThreadContext *rx, RexxObjectPtr port,
                                     const WireNativeEvent *event, size_t resident_count) {
    if(!rx || !port) return nullptr;
    if(!event || !event->source_id || !*event->source_id || !event->trigger) return rx->Nil();
    auto args=rx->NewArray(3);
    rx->ArrayPut(args,rx->String(event->source_id),1);
    if(std::strcmp(event->trigger,"RangeRequested")==0) {
        if(!resident_count || resident_count>512 || !event->detail_key ||
           std::strcmp(event->detail_key,"start") || !event->detail_value) return rx->Nil();
        rx->ArrayPut(args,rx->String(event->detail_value),2);
        rx->ArrayPut(args,rx->UnsignedInt64ToObject(resident_count),3);
        return rx->SendMessage(port,"CAPTURERANGE",args);
    }
    if(std::strcmp(event->trigger,"SelectionChanged")==0 &&
       (!event->detail_key || std::strcmp(event->detail_key,"identity") ||
        !event->detail_value || !*event->detail_value)) return rx->Nil();
    auto details=rx->NewDirectory();
    if(event->detail_key && event->detail_value)
        rx->DirectoryPut(details,rx->String(event->detail_value),event->detail_key);
    rx->ArrayPut(args,rx->String(event->trigger),2);
    rx->ArrayPut(args,details,3);
    return rx->SendMessage(port,"CAPTURENATIVE",args);
}
