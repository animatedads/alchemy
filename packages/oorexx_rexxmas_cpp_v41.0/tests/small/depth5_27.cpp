 struct S { union { int i; float f; } u; struct { int w, h; } v; };
int main(){ S s; s.u.i = 3; s.v.w = 4; std::cout << s.u.i << s.v.w << '\n'; return 0; }
