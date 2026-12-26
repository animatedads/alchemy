#include <iostream>
#include <set>
#include <string>
#include <vector>
#include <algorithm>
class Elevator { enum class Dir { Up, Down, Idle }; int floor = 0; Dir dir = Dir::Idle; std::set<int> stops; std::vector<std::string> log; void note(const std::string& s) { log.push_back(std::to_string(floor) + s); }
public: void call(int f) { if (f == floor) { note("="); return; } stops.insert(f); if (dir == Dir::Idle) dir = f > floor ? Dir::Up : Dir::Down; } bool step() { if (stops.empty()) { dir = Dir::Idle; return false; } if (dir == Dir::Up && *stops.rbegin() < floor) dir = Dir::Down; else if (dir == Dir::Down && *stops.begin() > floor) dir = Dir::Up; floor += dir == Dir::Up ? 1 : -1; if (stops.erase(floor)) note("*"); return true; } const auto& history() const { return log; } int at() const { return floor; } };
int main() { Elevator e; e.call(3); e.call(5); e.step(); e.call(0); e.call(2); int n = 0; while (e.step()) ++n; for (const auto& s : e.history()) std::cout << s << ' '; std::cout << n << ' ' << e.at() << '\n'; }
