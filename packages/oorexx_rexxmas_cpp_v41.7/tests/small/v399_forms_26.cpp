int main(){ std::string s = "42 7"; char* e; long a = std::strtol(s.c_str(), &e, 10); long b = std::strtol(e, &e, 10); std::cout << a << b << (*e == '\0'); return 0; }
