int main(){ std::string s = "abc"; const char* c = s.c_str(); s[0] = 'z'; std::cout << c; return 0; }
