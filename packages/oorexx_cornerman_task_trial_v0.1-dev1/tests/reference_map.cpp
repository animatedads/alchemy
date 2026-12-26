#include <iostream>
#include <map>
#include <sstream>
#include <string>
#include <cctype>
#include <iomanip>

bool parseAmount(const std::string& s, long long& cents) {
    size_t i = 0;
    bool neg = false;
    if (i < s.size() && s[i] == '-') { neg = true; i++; }
    size_t start = i;
    long long v = 0;
    while (i < s.size() && std::isdigit(static_cast<unsigned char>(s[i]))) { v = v * 10 + (s[i] - '0'); i++; }
    if (i == start) return false;
    v *= 100;
    if (i < s.size()) {
        if (s[i] != '.' || s.size() - i != 3) return false;
        if (!std::isdigit(s[i+1]) || !std::isdigit(s[i+2])) return false;
        v += (s[i+1] - '0') * 10 + (s[i+2] - '0');
    }
    cents = neg ? -v : v;
    return true;
}
std::string format(long long c) {
    std::ostringstream out;
    if (c < 0) { out << "-"; c = -c; }
    out << c / 100 << "." << std::setw(2) << std::setfill('0') << c % 100;
    return out.str();
}
bool nameOk(const std::string& s) {
    if (s.empty() || s.size() > 20) return false;
    for (char c : s) if (c < 'a' || c > 'z') return false;
    return true;
}
int main() {
    std::map<std::string, long long> sums;
    std::string line;
    long long total = 0;
    int n = 0;
    while (std::getline(std::cin, line)) {
        n++;
        if (line.empty()) continue;
        std::istringstream in(line);
        std::string name, amount, extra;
        long long c = 0;
        if (!(in >> name >> amount) || (in >> extra) || !nameOk(name) || !parseAmount(amount, c)) {
            std::cout << "bad line " << n << "\n";
            return 2;
        }
        sums[name] += c;
        total += c;
    }
    for (const auto& [name, sum] : sums) std::cout << name << " " << format(sum) << "\n";
    std::cout << "total " << format(total) << "\n";
    return 0;
}
