 struct R { int q; };
int main(){ R* r = new R{4}; void* a = r; R* b = (R*)a; std::cout << b->q; delete b; return 0; }
