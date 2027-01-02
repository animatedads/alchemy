int main(){ int w = 10, p = 3; std::cout << std::format("[{:{}.{}f}]", 3.14159265, w, p) << std::format("[{1:>{0}}]", 6, "hi"); return 0; }
