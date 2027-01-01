int main(){ char a[16] = "abcdef"; std::cout << std::strchr(a, 'd') << std::strrchr(a, 'c') << std::strstr(a, "cd") << (std::strchr(a, 'z') == nullptr); return 0; }
