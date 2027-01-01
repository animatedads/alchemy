 struct S { int kind; union { int i; float f; }; };
int main(){ S s; s.i = 3; std::cout << s.i << sizeof(S) << '\n'; return 0; }
