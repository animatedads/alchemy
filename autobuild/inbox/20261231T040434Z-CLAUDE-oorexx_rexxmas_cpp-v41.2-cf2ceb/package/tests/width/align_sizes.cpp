#include <bits/stdc++.h>
struct A { int i; double d; };
struct B { double d; int i; };
struct C { char c; double d; char e; };
struct D { int i; B b; };
struct E { int i; double a[2]; long long q; };
struct F { char c; long long q; };
union U { int i; double d; };
union V { double d; int i; };
struct G { float f; double d; float g; };
int main(){
  printf("%zu %zu %zu %zu %zu %zu %zu %zu %zu\n", sizeof(A), sizeof(B), sizeof(C), sizeof(D), sizeof(E), sizeof(F), sizeof(U), sizeof(V), sizeof(G));
  printf("%zu %zu %zu %zu %zu %zu\n", alignof(A), alignof(B), alignof(D), alignof(U), alignof(V), alignof(double));
  struct W { virtual ~W() {} int x; }; struct R { int& r; char c; }; printf("%zu %zu %zu\n", sizeof(W), sizeof(R), sizeof(void*));
}
