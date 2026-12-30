#include <stdio.h>

int copy(char *from, char *to) {
  char b[8];
  FILE *in = fopen(from, "r");
  FILE *out = fopen(to, "w");
  int n;
  int all = 0;
  while ((n = fread(b, 1, 8, in)) > 0) {
    fwrite(b, 1, n, out);
    all += n;
  }
  fclose(in);
  fclose(out);
  return all;
}

int main(void) {
  return copy("notes.txt", "copy.txt");
}
