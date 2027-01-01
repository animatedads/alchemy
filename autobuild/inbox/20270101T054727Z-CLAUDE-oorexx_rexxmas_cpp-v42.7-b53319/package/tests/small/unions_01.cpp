 struct S { union { struct { int r; } c; struct { int w, h; } q; }; };
int main(){ S s; s.c.r = 3; std::cout << s.c.r << '\n'; return 0; }
