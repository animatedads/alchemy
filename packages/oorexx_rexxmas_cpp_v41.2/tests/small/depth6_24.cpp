 #include <string>
int main(){ std::string s = "caf\xc3\xa9 \xe2\x82\xac"; std::cout << s.size() << s.length() << (int)(unsigned char)s[3] << s.substr(0, 3) << '\n'; return 0; }
