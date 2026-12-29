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
struct Log { std::string n; Log(std::string s) : n(s) { std::cout << "+" << n; } ~Log() { std::cout << "-" << n; } };
void f(int k) { Log a("a"); if (k) { Log b("b"); throw std::runtime_error("x"); } Log c("c"); }
int main() { f(0); std::cout << "|"; try { f(1); } catch (std::exception& e) { std::cout << e.what(); } std::cout << "|"; { auto p = std::make_shared<Log>("p"); auto q = p; std::cout << p.use_count(); p.reset(); std::cout << q.use_count(); } std::cout << "\n"; return 0; }
