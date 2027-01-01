 #include <string>
int main(){ std::cout << std::stoi("0x1A", nullptr, 0) << ' ' << std::stoi("077", nullptr, 0) << ' ' << std::stoi("-12", nullptr, 0) << ' ' << std::stol("0", nullptr, 0) << ' ' << std::stoi("0xg", nullptr, 0) << ' ' << std::stoi("08", nullptr, 0) << '\n'; return 0; }
