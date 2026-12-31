#include <iostream>
#include <string>
#include <unordered_map>
#include <optional>
#include <stdexcept>
class InsufficientFunds : public std::runtime_error { int need_; public: InsufficientFunds(int n) : std::runtime_error("insufficient funds"), need_(n) {} int need() const noexcept { return need_; } };
class Account { std::string id_; long cents_ = 0; static int count_; public: explicit Account(std::string id) : id_(std::move(id)) { ++count_; }
  void deposit(long c) { if (c <= 0) throw std::invalid_argument("amount"); cents_ += c; }
  void withdraw(long c) { if (c > cents_) throw InsufficientFunds(static_cast<int>(c - cents_)); cents_ -= c; }
  long balance() const { return cents_; } const std::string& id() const { return id_; } static int count() { return count_; } };
int Account::count_ = 0;
class Bank { std::unordered_map<std::string, Account> m; public:
  Account& open(const std::string& id) { auto [it, ok] = m.try_emplace(id, id); if (!ok) throw std::logic_error("exists: " + id); return it->second; }
  std::optional<long> balance(const std::string& id) const { if (auto it = m.find(id); it != m.end()) return it->second.balance(); return std::nullopt; }
  void transfer(const std::string& a, const std::string& b, long c) { Account& x = m.at(a); Account& y = m.at(b); x.withdraw(c); y.deposit(c); } };
int main() {
  Bank b; b.open("alice").deposit(10000); b.open("bob"); b.transfer("alice", "bob", 2550);
  std::cout << *b.balance("alice") << ' ' << b.balance("bob").value() << ' ' << b.balance("zed").value_or(-1) << '\n';
  try { b.transfer("bob", "alice", 9999); } catch (const InsufficientFunds& e) { std::cout << e.what() << ' ' << e.need() << '\n'; }
  try { b.open("bob"); } catch (const std::exception& e) { std::cout << e.what() << '\n'; }
  try { b.transfer("bob", "nobody", 1); } catch (const std::out_of_range&) { std::cout << "no such account\n"; }
  std::cout << Account::count() << '\n';
}
