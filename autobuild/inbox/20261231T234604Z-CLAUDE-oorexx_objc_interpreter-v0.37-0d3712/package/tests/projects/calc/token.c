#include "token.h"
#include <ctype.h>
#include <stdlib.h>
static const char *const names[T_COUNT] = {
#define X(n, p) [T_##n] = #n,
  TOKENS(X)
#undef X
};
static const unsigned char levels[] = {
#define X(n, p) p,
  TOKENS(X)
#undef X
};
const char *token_name(token_kind k) { return k < T_COUNT ? names[k] : "?"; }
int token_level(token_kind k) { return levels[k]; }
token next_token(const char *s, int *pos) {
  while (isspace((unsigned char)s[*pos])) ++*pos;
  token t = { .at = *pos }; char c = s[*pos];
  if (!c) { t.kind = T_END; return t; }
  if (isdigit((unsigned char)c) || c == '.') { char *e; t.value = strtod(s + *pos, &e); t.kind = T_NUM; *pos = (int)(e - s); return t; }
  ++*pos;
  switch (c) { case '+': t.kind = T_ADD; break; case '-': t.kind = T_SUB; break; case '*': t.kind = T_MUL; break; case '/': t.kind = T_DIV; break; case '(': t.kind = T_LP; break; case ')': t.kind = T_RP; break; default: t.kind = T_BAD; }
  return t;
}
