int main(){ int n = 5; const void* a = &n; std::cout << *static_cast<const int*>(a); return 0; }
