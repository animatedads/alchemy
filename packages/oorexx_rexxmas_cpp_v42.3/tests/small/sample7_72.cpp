 std::string hm(int m) { char b[8]; std::snprintf(b, sizeof b, "%02d:%02d", m / 60, m % 60); return b; }
int main(){ std::cout << hm(65) << std::setw(8) << std::left << 3 << '|' << hm(600); return 0; }
