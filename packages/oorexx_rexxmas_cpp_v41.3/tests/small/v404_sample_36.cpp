 #include <filesystem>
int main(){ namespace fs = std::filesystem; fs::path p = "/usr/local/lib/libx.so.1"; std::cout << p.filename() << p.extension() << p.parent_path() << p.stem() << (p / "y").string() << p.is_absolute() << '\n'; return 0; }
