 using namespace std::filesystem;
int main(){ path p = "/usr/lib/a.txt"; std::cout << p.filename() << p.extension() << p.parent_path() << p.stem() << '\n'; path q = p.parent_path() / "b"; std::cout << q.string() << q.has_extension(); return 0; }
