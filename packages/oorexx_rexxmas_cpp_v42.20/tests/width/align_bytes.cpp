#include <bits/stdc++.h>
struct A { int i; double d; };
int main(){
  A a{1, 1.5}; unsigned char raw[sizeof(A)]; std::memcpy(raw, &a, sizeof(A)); for (unsigned char x : raw) printf("%02x", x); printf("\n");
  A b{}; std::memcpy(&b, raw, sizeof(A)); A arr[2] = {{1, 2.0}, {3, 4.0}}; printf("%d %g %zu %g\n", b.i, b.d, sizeof(arr), arr[1].d);
  unsigned char* p = reinterpret_cast<unsigned char*>(&a); p[11] = 1; printf("%d %d %d\n", p[3], p[4], (int)(a.d > 1.5));
}
