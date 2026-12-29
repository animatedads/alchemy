#include <iostream>
#include <sstream>
#include <map>
#include <string>
#include <stdexcept>
#include <optional>
#include <algorithm>
class Config { std::map<std::string, std::map<std::string, std::string>> d; static std::string trim(const std::string& s) { const char* ws = " \t\r"; auto b = s.find_first_not_of(ws); return b == std::string::npos ? "" : s.substr(b, s.find_last_not_of(ws) - b + 1); }
public: static Config load(std::istream& in) { Config c; std::string line, sec; for (int n = 1; std::getline(in, line); ++n) { line = trim(line.substr(0, line.find('#'))); if (line.empty()) continue; if (line.front() == '[') { if (line.back() != ']') throw std::runtime_error("line " + std::to_string(n) + ": bad section"); sec = line.substr(1, line.size() - 2); c.d[sec]; continue; } auto eq = line.find('='); if (eq == std::string::npos) throw std::runtime_error("line " + std::to_string(n) + ": expected ="); c.d[sec][trim(line.substr(0, eq))] = trim(line.substr(eq + 1)); } return c; }
  std::optional<std::string> get(const std::string& s, const std::string& k) const { if (auto i = d.find(s); i != d.end()) if (auto j = i->second.find(k); j != i->second.end()) return j->second; return std::nullopt; } int num(const std::string& s, const std::string& k, int def) const { auto v = get(s, k); if (!v) return def; try { return std::stoi(*v); } catch (const std::invalid_argument&) { return def; } } void save(std::ostream& o) const { for (auto& [s, kv] : d) { if (!s.empty()) o << '[' << s << "]\n"; for (auto& [k, v] : kv) o << k << " = " << v << '\n'; } } };
int main() { std::istringstream in("name = demo # x\n[net]\nport=8080\nhost =  local host \n\n[empty]\n[ui]\nscale = big\n"); auto c = Config::load(in); c.save(std::cout); std::cout << c.num("net", "port", 1) + 1 << c.num("ui", "scale", 3) << c.get("ui", "x").value_or("none") << '\n'; for (std::string bad : {"[a\nx=1", "a=1\nb"}) { std::istringstream s(bad); try { Config::load(s); } catch (const std::exception& e) { std::cout << e.what() << '\n'; } } }
