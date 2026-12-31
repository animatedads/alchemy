 struct R { int q; };
int main(){ R r{5}; void* a = &r; R* b = static_cast<R*>(a); b->q = 6; std::cout << r.q; return 0; }
