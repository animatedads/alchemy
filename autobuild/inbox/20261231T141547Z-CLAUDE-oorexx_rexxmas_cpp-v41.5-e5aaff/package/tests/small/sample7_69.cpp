int main(){ std::string s = "ab"; const char* c = s.c_str(); c = "q"; s += s; std::cout << c << s; return 0; }
