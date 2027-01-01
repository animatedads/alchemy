int main(){ std::string s = "hi"; int n = 0; for (size_t i = 0; s[i]; ++i) ++n; std::cout << n << (s[2] == '\0'); return 0; }
