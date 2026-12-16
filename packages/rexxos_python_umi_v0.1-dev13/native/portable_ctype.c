/* Architecture: Tom Dyer. GNU x86-64 C locale only. Read-only tables;
 * locator pointers are guest-global in the single-execution-context profile. */
#include <limits.h>
_Static_assert(CHAR_BIT==8&&sizeof(unsigned short)==2&&sizeof(int)==4,"ctype ABI");
#include "portable_ctype_tables.h"
static const unsigned short *class_view=classes+128;
static const int *lower_view=lower+128,*upper_view=upper+128;
const unsigned short **__ctype_b_loc(void){return &class_view;}
const int **__ctype_tolower_loc(void){return &lower_view;}
const int **__ctype_toupper_loc(void){return &upper_view;}
