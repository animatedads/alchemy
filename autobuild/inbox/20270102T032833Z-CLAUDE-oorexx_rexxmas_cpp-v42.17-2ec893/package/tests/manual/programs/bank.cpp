#include <bits/stdc++.h>
using namespace std;
class InsufficientFunds : public runtime_error { public: double short_by; InsufficientFunds(double s) : runtime_error("insufficient funds"), short_by(s) {} };
class Account {
  static int nextId;
protected:
  int id; string owner; double balance = 0; vector<string> log;
public:
  Account(string o, double b) : id(nextId++), owner(move(o)), balance(b) {}
  virtual ~Account() = default;
  virtual void withdraw(double a) { if (a > balance) throw InsufficientFunds(a - balance); balance -= a; log.push_back("w " + to_string(a)); }
  void deposit(double a) { if (a <= 0) throw invalid_argument("bad deposit"); balance += a; log.emplace_back("d " + std::to_string(a)); }
  double get() const { return balance; }
  const string& name() const { return owner; }
  int key() const { return id; }
  virtual string kind() const = 0;
  friend ostream& operator<<(ostream& os, const Account& a) { return os << a.kind() << '#' << a.id << ' ' << a.owner << ' ' << fixed << setprecision(2) << a.balance; }
  const vector<string>& history() const { return log; }
};
int Account::nextId = 100;
struct Savings : Account { using Account::Account; string kind() const override { return "savings"; } void accrue(double r) { balance *= 1 + r; } };
struct Current : Account { double limit = 50; using Account::Account; string kind() const override { return "current"; }
  void withdraw(double a) override { if (a > balance + limit) throw InsufficientFunds(a - balance - limit); balance -= a; } };
class Bank {
  map<int, unique_ptr<Account>> accounts;
public:
  template<class T> T& open(const string& o, double b) { auto p = make_unique<T>(o, b); T& r = *p; accounts[r.key()] = move(p); return r; }
  Account* find(int k) { auto it = accounts.find(k); return it == accounts.end() ? nullptr : it->second.get(); }
  bool transfer(int from, int to, double a) {
    auto f = find(from), t = find(to);
    if (!f || !t) return false;
    try { f->withdraw(a); t->deposit(a); }
    catch (const InsufficientFunds& e) { cout << "failed: " << e.what() << " by " << e.short_by << '\n'; return false; }
    return true;
  }
  double total() const { return accumulate(accounts.begin(), accounts.end(), 0.0, [](double s, const auto& kv) { return s + kv.second->get(); }); }
  vector<const Account*> ranked() const { vector<const Account*> v; for (auto& [k, p] : accounts) v.push_back(p.get()); sort(v.begin(), v.end(), [](auto a, auto b) { return a->get() > b->get(); }); return v; }
};
int main() {
  Bank b;
  auto& s = b.open<Savings>("ann", 100);
  auto& c = b.open<Current>("bob", 20);
  b.open<Savings>("cat", 500.5);
  cout << boolalpha << b.transfer(s.key(), c.key(), 40) << '\n';
  cout << b.transfer(c.key(), s.key(), 500) << '\n';
  cout << b.transfer(c.key(), 999, 1) << '\n';
  try { s.deposit(-1); } catch (const exception& e) { cout << e.what() << endl; }
  s.accrue(0.1);
  for (auto a : b.ranked()) cout << *a << '\n';
  printf("total %.3f\n", b.total());
  for (const auto& h : s.history()) cout << h << ';';
  if (auto p = dynamic_cast<Savings*>(b.find(100)); p) cout << "\nfound " << p->name();
  cout << endl;
}
