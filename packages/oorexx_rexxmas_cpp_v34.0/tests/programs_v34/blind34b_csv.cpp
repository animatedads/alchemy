#include <iostream>
#include <sstream>
#include <vector>
#include <string>
#include <map>
#include <iomanip>
#include <algorithm>
#include <numeric>
struct Row { std::string dept, name; double pay; int age; };
std::istream& operator>>(std::istream& in, Row& r) { std::string line; if (!std::getline(in, line)) return in; std::istringstream ss(line); std::string f; std::getline(ss, r.dept, ','); std::getline(ss, r.name, ','); std::getline(ss, f, ','); r.pay = std::stod(f); std::getline(ss, f); r.age = std::stoi(f); return in; }
int main() {
    std::istringstream data("eng,ann,120.5,34\nops,bob,80,45\neng,cid,99.25,28\nops,dee,101,39\nhr,eve,70,51\n"); std::vector<Row> rows; Row r; while (data >> r) rows.push_back(r);
    std::map<std::string, std::vector<const Row*>> by; for (const auto& x : rows) by[x.dept].push_back(&x);
    std::cout << std::left << std::setw(6) << "dept" << std::right << std::setw(4) << "n" << std::setw(10) << "mean" << "  oldest\n" << std::fixed << std::setprecision(2);
    for (const auto& [d, v] : by) { double sum = std::accumulate(v.begin(), v.end(), 0.0, [](double s, const Row* p) { return s + p->pay; }); auto o = *std::max_element(v.begin(), v.end(), [](const Row* a, const Row* b) { return a->age < b->age; }); std::cout << std::left << std::setw(6) << d << std::right << std::setw(4) << v.size() << std::setw(10) << sum / v.size() << "  " << o->name << '\n'; }
    std::sort(rows.begin(), rows.end(), [](const Row& a, const Row& b) { return std::tie(a.dept, b.pay) < std::tie(b.dept, a.pay); }); for (auto& x : rows) std::cout << x.name << ' '; std::cout << '\n'; }
