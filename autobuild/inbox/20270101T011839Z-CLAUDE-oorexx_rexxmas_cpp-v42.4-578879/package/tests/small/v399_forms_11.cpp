int main(){ char a[16] = "abc"; std::strcat(a, "def"); std::cout << a << std::strlen(a) << std::strcmp(a, "abcdef") << (std::strcmp("a", "b") < 0) << std::strncmp("abc", "abd", 2); return 0; }
