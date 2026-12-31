#include "eval.h"
#include "token.h"
#include <stddef.h>
enum { DEPTH = 16 };
static struct { double v[DEPTH]; int nv; token_kind op[DEPTH]; int no; } st;
static bool apply(void) {
  if (st.nv < 2 || st.no < 1) return false;
  double b = st.v[--st.nv], *a = &st.v[st.nv - 1];
  switch (st.op[--st.no]) { case T_ADD: *a += b; return true; case T_SUB: *a -= b; return true; case T_MUL: *a *= b; return true; case T_DIV: if (b == 0) return false; *a /= b; return true; default: return false; }
}
#define FAIL(w) do { if (err) { err->at = t.at; err->why = (w); } return false; } while (0)
bool evaluate(const char *text, double *out, eval_error *err) {
  int pos = 0; st.nv = st.no = 0; token t;
  do {
    t = next_token(text, &pos);
    switch (t.kind) {
      case T_NUM: st.v[st.nv++] = t.value; break;
      case T_LP: st.op[st.no++] = T_LP; break;
      case T_RP: while (st.no && st.op[st.no - 1] != T_LP) if (!apply()) FAIL("syntax"); if (!st.no) FAIL("no ("); st.no--; break;
      case T_BAD: FAIL(token_name(T_BAD));
      case T_END: while (st.no) if (!apply()) FAIL("syntax"); break;
      default: while (st.no && token_level(st.op[st.no - 1]) >= token_level(t.kind)) if (!apply()) FAIL("syntax"); st.op[st.no++] = t.kind;
    }
  } while (t.kind != T_END);
  if (st.nv != 1) FAIL("values"); *out = st.v[0]; return true;
}
