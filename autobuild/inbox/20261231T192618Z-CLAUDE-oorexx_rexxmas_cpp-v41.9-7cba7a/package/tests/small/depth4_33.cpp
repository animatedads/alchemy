 void work(int& out, int k) { out = k * 2; } int main2() { int r = 0; std::thread t(work, std::ref(r), 21); t.join(); return r; }
int main(){ std::cout << main2() << "\n"; return 0; }
