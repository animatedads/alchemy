#include <iostream>
#include <vector>
#include <string>
#include <map>
#include <set>
#include <algorithm>
#include <memory>
#include <functional>
#include <numeric>
#include <sstream>
#include <iomanip>
#include <optional>
#include <array>
#include <queue>
#include <stack>
#include <deque>
#include <list>
#include <unordered_map>
#include <unordered_set>
#include <variant>
#include <tuple>
#include <cmath>
#include <cstdint>
#include <stdexcept>
#include <type_traits>
#include <utility>
#include <cassert>
#include <climits>
#include <chrono>
class Editor {
    struct Cmd { virtual ~Cmd() = default; virtual void redo(std::string&) = 0; virtual void undo(std::string&) = 0; };
    struct Insert final : Cmd { std::size_t at; std::string t; Insert(std::size_t a, std::string s) : at(a), t(std::move(s)) {} void redo(std::string& d) override { d.insert(at, t); } void undo(std::string& d) override { d.erase(at, t.size()); } };
    struct Erase final : Cmd { std::size_t at, n; std::string gone; Erase(std::size_t a, std::size_t k) : at(a), n(k) {} void redo(std::string& d) override { gone = d.substr(at, n); d.erase(at, n); } void undo(std::string& d) override { d.insert(at, gone); } };
    std::string doc; std::vector<std::unique_ptr<Cmd>> done, undone;
    void apply(std::unique_ptr<Cmd> c) { c->redo(doc); done.push_back(std::move(c)); undone.clear(); }
public:
    Editor& insert(std::size_t at, std::string s) { apply(std::make_unique<Insert>(at, std::move(s))); return *this; } Editor& erase(std::size_t at, std::size_t n) { apply(std::make_unique<Erase>(at, n)); return *this; }
    bool undo() { if (done.empty()) return false; done.back()->undo(doc); undone.push_back(std::move(done.back())); done.pop_back(); return true; }
    bool redo() { if (undone.empty()) return false; undone.back()->redo(doc); done.push_back(std::move(undone.back())); undone.pop_back(); return true; }
    const std::string& text() const { return doc; }
};
int main() { Editor e; e.insert(0, "hello world").erase(0, 6).insert(5, "!"); std::cout << e.text() << '\n'; e.undo(); e.undo(); std::cout << e.text() << '\n'; e.redo(); std::cout << e.text() << e.redo() << e.redo() << '\n'; e.undo(); e.insert(0, ">"); std::cout << e.text() << e.redo() << '\n'; while (e.undo()) {} std::cout << '[' << e.text() << "]\n"; }
