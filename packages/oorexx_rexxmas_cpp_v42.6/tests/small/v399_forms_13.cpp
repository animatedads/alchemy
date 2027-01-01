int main(){ char b[8]; std::strncpy(b, "xyz", 8); std::cout << b << std::strlen(b) << (int)b[5]; std::memset(b, 'k', 3); std::cout << b << std::memcmp("ab", "ac", 2); return 0; }
