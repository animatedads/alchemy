 struct R { int q; };
int main(){ R r[2] = {{1},{2}}; const void* a = r; const R* b = (const R*)a; std::cout << b[0].q << b[1].q; return 0; }
