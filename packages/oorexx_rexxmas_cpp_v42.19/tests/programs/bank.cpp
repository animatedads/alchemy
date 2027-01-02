#include <iostream>
#include <vector>
#include <string>
#include <map>
#include <set>
#include <algorithm>
#include <memory>
#include <sstream>
#include <iomanip>
#include <stdexcept>
#include <queue>
#include <stack>
#include <functional>
#include <numeric>
#include <optional>
#include <cmath>
class Account { double balance; std::string owner; public: Account(std::string o, double b) : balance(b), owner(o) {} void deposit(double x) { if (x <= 0) throw std::invalid_argument("bad amount"); balance += x; } bool withdraw(double x) { if (x > balance) return false; balance -= x; return true; } double get() const { return balance; } const std::string& name() const { return owner; } };
int main() { Account a("Ann", 100); a.deposit(50.5); std::cout << a.withdraw(500) << a.withdraw(20) << " " << a.name() << " " << a.get() << "\n"; try { a.deposit(-1); } catch (const std::invalid_argument& e) { std::cout << "error: " << e.what() << "\n"; } return 0; }
