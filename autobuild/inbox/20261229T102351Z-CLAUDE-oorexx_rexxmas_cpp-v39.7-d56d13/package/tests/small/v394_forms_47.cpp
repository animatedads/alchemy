 namespace fs = std::filesystem; using namespace fs; void show(const path& p) { std::cout << p.string() << ' '; }
int main(){ std::vector<path> v{path("b/x"), path("a") / "y"}; std::sort(v.begin(), v.end()); for (const path& e : v) show(e); path r; std::cout << r.empty() << (path("a/b") == path("a") / "b"); return 0; }
