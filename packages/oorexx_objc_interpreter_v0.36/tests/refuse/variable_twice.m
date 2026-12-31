// expect DUPLICATE 4
int main(void) {
  int a = 1; { int a = 2; if (a == 1) return 1; }
  long a = 3;
  return (int)a;
}
