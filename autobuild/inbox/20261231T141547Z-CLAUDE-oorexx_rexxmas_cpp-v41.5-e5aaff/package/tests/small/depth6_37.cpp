 #include <string>
int main(){ std::string a; a = "xy\0z"; a += "q\0r"; std::cout << a.size() << a << '\n'; return 0; }
