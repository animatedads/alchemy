int main(){ std::string s = "ab"; const char* c = s.c_str(); std::cout << c << s; c = s.c_str(); std::cout << c; return 0; }
