 int g(int n) { if (n > 5) { back: return n; } n += 10; goto back; }
int main(){ std::cout << g(2) << '\n'; return 0; }
