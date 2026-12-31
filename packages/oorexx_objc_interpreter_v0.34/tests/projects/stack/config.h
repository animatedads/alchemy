#pragma once
#define GROW 2
#if GROW > 1 && !defined(SMALL)
# define FIRST (GROW * 2)
#else
# define FIRST 1
#endif
