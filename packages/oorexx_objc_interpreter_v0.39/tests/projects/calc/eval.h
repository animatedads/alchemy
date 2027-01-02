#pragma once
#include <stdbool.h>
typedef struct eval_error { int at; const char *why; } eval_error;
bool evaluate(const char *text, double *out, eval_error *err);
