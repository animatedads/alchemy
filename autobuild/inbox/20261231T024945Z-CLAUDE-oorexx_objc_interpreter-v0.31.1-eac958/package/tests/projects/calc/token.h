#ifndef TOKEN_H
#define TOKEN_H
#define TOKENS(X) X(NUM, 0) X(ADD, 1) X(SUB, 1) X(MUL, 2) X(DIV, 2) X(LP, 0) X(RP, 0) X(END, 0) X(BAD, 0)
typedef enum {
#define X(n, p) T_##n,
  TOKENS(X)
#undef X
  T_COUNT
} token_kind;
typedef struct { token_kind kind; double value; int at; } token;
const char *token_name(token_kind k);
int token_level(token_kind k);
token next_token(const char *s, int *pos);
#endif
