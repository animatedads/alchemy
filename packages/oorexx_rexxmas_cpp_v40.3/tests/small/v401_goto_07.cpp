 #include <iostream>
int main(){ int i = 0; for (;;) { if (i == 2) goto out; ++i; std::cout << i; } out: std::cout << 'o'; goto end; std::cout << 'x'; end: std::cout << '\n'; return 0; }
