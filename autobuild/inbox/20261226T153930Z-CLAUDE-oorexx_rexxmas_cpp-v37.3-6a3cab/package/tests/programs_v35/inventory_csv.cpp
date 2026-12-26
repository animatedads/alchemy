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
enum class Kind { Tool, Food, Toy };
std::istream& operator>>(std::istream& is, Kind& k) { std::string s; if (is >> s) { if (s == "tool") k = Kind::Tool; else if (s == "food") k = Kind::Food; else if (s == "toy") k = Kind::Toy; else is.setstate(std::ios::failbit); } return is; }
struct Item { std::string name; Kind kind; int qty; double price; };
std::istream& operator>>(std::istream& is, Item& it) { return is >> std::quoted(it.name) >> it.kind >> it.qty >> it.price; }
int main() { std::istringstream in("\"claw hammer\" tool 3 12.50\nbread food 10 1.2\n\"bad\" thing 1 1\nkite toy 2 7.25\n"); std::vector<Item> items; std::string line; int bad = 0; while (std::getline(in, line)) { std::istringstream ls(line); Item it; if (ls >> it) items.push_back(it); else ++bad; }
    std::map<Kind, double> worth; for (const auto& [name, kind, qty, price] : items) worth[kind] += qty * price;
    std::cout << std::fixed << std::setprecision(2); for (auto [k, w] : worth) std::cout << static_cast<int>(k) << '=' << w << ' '; auto best = std::max_element(items.begin(), items.end(), [](const Item& a, const Item& b) { return a.price < b.price; }); std::cout << std::quoted(best->name) << ' ' << bad << ' ' << std::setw(8) << std::right << best->price << '|' << std::left << std::setw(6) << items[1].name.substr(0, 3) << "|\n"; }
