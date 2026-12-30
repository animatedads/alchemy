 enum A { a0 }; enum G { g0 = 5000000000 }; enum H { h0 = -1, h1 = 5000000000 };
int main(){ G g = g0; H h = h1; std::cout << sizeof(g) << sizeof(G) << sizeof(h) << (g == 5000000000) << (h > 4000000000) << sizeof(A) << alignof(H) << (g + 1) << ' ' << std::is_enum_v<G>; struct W { char c; H h; }; std::cout << sizeof(W); return 0; }
