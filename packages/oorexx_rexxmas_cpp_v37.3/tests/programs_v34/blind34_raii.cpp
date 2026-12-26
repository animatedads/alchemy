#include <iostream>
#include <string>
#include <utility>
class Handle {
  std::string name; bool owned;
public:
  explicit Handle(std::string n) : name(std::move(n)), owned(true) { std::cout << "open " << name << '\n'; }
  Handle(const Handle&) = delete; Handle& operator=(const Handle&) = delete;
  Handle(Handle&& o) noexcept : name(std::move(o.name)), owned(std::exchange(o.owned, false)) { std::cout << "move\n"; }
  Handle& operator=(Handle&& o) noexcept { if (this != &o) { close(); name = std::move(o.name); owned = std::exchange(o.owned, false); } return *this; }
  ~Handle() { close(); }
  void close() { if (owned) { std::cout << "close " << name << '\n'; owned = false; } }
  explicit operator bool() const { return owned; }
};
Handle make(const std::string& n) { Handle h(n); return h; }
void sink(Handle h) { std::cout << "sink " << static_cast<bool>(h) << '\n'; }
int main() {
  Handle a = make("a"); Handle b("b");
  { Handle c("c"); throw_test: ; }
  a = std::move(b);
  std::cout << std::boolalpha << static_cast<bool>(a) << !b << '\n';
  sink(std::move(a));
  try { Handle t("t"); throw 42; } catch (int x) { std::cout << "caught " << x << '\n'; }
  if (a) std::cout << "never\n"; else std::cout << "empty\n";
}
