// filesystem paths and files
#include <algorithm>
#include <cstdio>
#include <filesystem>
#include <fstream>
#include <iomanip>
#include <iostream>
#include <iterator>
#include <set>
#include <sstream>
#include <string>
#include <system_error>
#include <vector>
namespace fs = std::filesystem;
struct TempDir { fs::path p; explicit TempDir(const std::string& n) : p(fs::temp_directory_path() / n) { fs::remove_all(p); fs::create_directories(p); } ~TempDir() { std::error_code ec; fs::remove_all(p, ec); } };
void write(const fs::path& p, std::string_view s) { std::ofstream(p, std::ios::binary) << s; } std::string slurp(const fs::path& p) { std::ifstream f(p); return {std::istreambuf_iterator<char>(f), {}}; }
int main() {
  fs::path p = "/usr/./lib/../share/doc.tar.gz"; std::cout << p.filename() << p.stem() << p.extension() << p.parent_path().string() << ' ' << p.lexically_normal().string() << p.is_absolute() << '\n'; fs::path q("a/b"); q /= "c.txt"; std::cout << q.string() << ' ' << q.replace_extension(".md").string() << ' ' << q.replace_filename("z").string() << ' ' << fs::path("/a/b/c").lexically_relative("/a/d").string() << '\n'; for (auto& e : fs::path("/x/y/z.t")) std::cout << e.string() << '|'; std::cout << (fs::path("a//b") == fs::path("a/b")) << fs::path("x").has_extension() << fs::path(".hidden").extension().empty() << '\n';
  TempDir t("rexxmas_p6_test"); write(t.p / "one.txt", "hello\nworld\n"); write(t.p / "two.dat", std::string(100, 'x')); fs::create_directories(t.p / "sub/deep"); write(t.p / "sub/deep/three.txt", "3"); std::cout << fs::exists(t.p / "one.txt") << fs::exists(t.p / "none") << fs::is_directory(t.p / "sub") << fs::is_regular_file(t.p / "one.txt") << ' ' << fs::file_size(t.p / "two.dat") << '\n'; std::set<std::string> names; for (const auto& e : fs::directory_iterator(t.p)) names.insert(e.path().filename().string() + (e.is_directory() ? "/" : "")); for (auto& n : names) std::cout << n << ' '; std::vector<std::string> all; std::uintmax_t total = 0; for (const fs::directory_entry& e : fs::recursive_directory_iterator(t.p)) if (e.is_regular_file()) { all.push_back(fs::relative(e.path(), t.p).generic_string()); total += e.file_size(); } std::sort(all.begin(), all.end()); for (auto& a : all) std::cout << a << ','; std::cout << total << '\n';
  fs::copy_file(t.p / "one.txt", t.p / "copy.txt"); std::cout << slurp(t.p / "copy.txt").size(); fs::rename(t.p / "copy.txt", t.p / "moved.txt"); std::cout << fs::exists(t.p / "copy.txt") << fs::exists(t.p / "moved.txt"); std::error_code ec; std::cout << fs::copy_file(t.p / "one.txt", t.p / "moved.txt", ec) << bool(ec) << fs::copy_file(t.p / "two.dat", t.p / "moved.txt", fs::copy_options::overwrite_existing) << fs::file_size(t.p / "moved.txt"); std::cout << ' ' << fs::remove(t.p / "moved.txt") << fs::remove(t.p / "moved.txt") << fs::remove_all(t.p / "sub") << '\n'; try { fs::file_size(t.p / "gone"); } catch (const fs::filesystem_error& e) { std::cout << e.code().value() << (e.code() == std::errc::no_such_file_or_directory) << e.path1().filename() << '\n'; } auto sz = fs::file_size(t.p / "gone", ec); std::cout << (sz == static_cast<std::uintmax_t>(-1)) << ec.message() << '\n';
  { std::fstream f(t.p / "rw.bin", std::ios::in | std::ios::out | std::ios::trunc | std::ios::binary); for (int i = 0; i < 5; ++i) f.write(reinterpret_cast<const char*>(&i), sizeof i); f.seekg(2 * sizeof(int)); int v = 0; f.read(reinterpret_cast<char*>(&v), sizeof v); std::cout << v; f.seekp(0); v = 99; f.write(reinterpret_cast<const char*>(&v), sizeof v); f.seekg(0); f.read(reinterpret_cast<char*>(&v), sizeof v); std::cout << ' ' << v << ' ' << f.tellg() << '\n'; } std::ofstream app(t.p / "one.txt", std::ios::app); app << "more"; app.close(); std::ifstream in(t.p / "one.txt"); int no = 0; for (std::string l; std::getline(in, l);) std::cout << ++no << ':' << l << ' '; std::cout << in.eof() << in.fail() << '\n'; fs::resize_file(t.p / "one.txt", 3); std::cout << slurp(t.p / "one.txt") << fs::is_empty(t.p / "one.txt") << '\n'; }
