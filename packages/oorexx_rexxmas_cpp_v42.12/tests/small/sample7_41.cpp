int main(){ std::string s = "ab"; std::cout << std::strlen(s.c_str()); s += "cd"; std::cout << s.c_str(); s = "x"; std::printf("%s", s.c_str()); return 0; }
