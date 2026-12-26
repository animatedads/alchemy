#ifndef CREXX_UMI_SERVICE_H
#define CREXX_UMI_SERVICE_H

#include "bank.h"
#include "rxvml.h"

/* Register the mailbox-ABI-2 MI service function on one running invocation.
 * cREXX calls it through its ADDRESS UMISERVICE environment. */
int crx_service_register(rxvml_context *, crx_bank *);

#endif
