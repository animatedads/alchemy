#include "oorexxapi.h"
#include "NativeCText.hpp"
RexxRoutine0(RexxStringObject, SysVersion) {
    return context->NewStringFromAsciiz("RexxOS-uMI 0.1-dev28");
}
RexxRoutine1(RexxStringObject, SysGetErrorText, int32_t, error) {
    const char *message=umi_error_text(error);
    return message?context->NewStringFromAsciiz(message):context->NullString();
}
