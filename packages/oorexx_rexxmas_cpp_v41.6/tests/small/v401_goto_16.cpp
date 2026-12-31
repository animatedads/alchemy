 #include <iostream>
int main(){ int state = 0, out = 0; goto resume; while (true) { state = 1; resume: if (state == 0) { out += 1; state = 2; continue; } out += 10; if (out > 30) break; } std::cout << out << state << '\n'; return 0; }
