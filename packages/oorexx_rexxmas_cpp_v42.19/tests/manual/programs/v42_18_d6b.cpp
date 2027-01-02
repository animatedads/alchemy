// iostreams: custom streambuf, manipulators, parsing records, state flags, tables
#include <algorithm>
#include <array>
#include <cctype>
#include <iomanip>
#include <ios>
#include <iostream>
#include <iterator>
#include <limits>
#include <locale>
#include <map>
#include <numeric>
#include <optional>
#include <sstream>
#include <streambuf>
#include <string>
#include <tuple>
#include <vector>
struct Date { int y, m, d; friend std::ostream& operator<<(std::ostream& o, const Date& t) { auto f = o.fill('0'); auto fl = o.flags(); o << std::dec << std::setw(4) << t.y << '-' << std::setw(2) << t.m << '-' << std::setw(2) << t.d; o.fill(f); o.flags(fl); return o; } friend std::istream& operator>>(std::istream& i, Date& t) { char a = 0, b = 0; Date r{}; if (i >> r.y >> a >> r.m >> b >> r.d) { if (a == '-' && b == '-' && r.m >= 1 && r.m <= 12 && r.d >= 1 && r.d <= 31) t = r; else i.setstate(std::ios::failbit); } return i; } };
struct money { long cents; }; std::ostream& operator<<(std::ostream& o, money m) { std::ostringstream t; t << (m.cents < 0 ? "-" : "") << '$' << std::abs(m.cents) / 100 << '.' << std::setw(2) << std::setfill('0') << std::abs(m.cents) % 100; return o << t.str(); }
std::ostream& rule(std::ostream& o) { return o << std::string(20, '-') << '\n'; } struct pad { int n; friend std::ostream& operator<<(std::ostream& o, pad p) { while (p.n-- > 0) o.put('.'); return o; } };
struct Row { Date when; std::string what; long cents; }; std::optional<Row> parse(const std::string& line) { std::istringstream in(line); Row r{}; double amount; if (!(in >> r.when)) return {}; in >> std::ws; if (in.peek() == '"') in >> std::quoted(r.what); else std::getline(in, r.what, ','); if (in.peek() == ',') in.ignore(); if (!(in >> amount)) return {}; r.cents = static_cast<long>(amount * 100 + (amount < 0 ? -0.5 : 0.5)); std::string rest; if (in >> rest) return std::nullopt; return r; }
int main() {
  std::stringstream file("2024-03-09 coffee beans, 12.50\n2024-02-30 \"rent, \\\"flat\\\"\", -900\nbad line\n2023-13-01 x,1\n2024-01-05 tea,3.999 junk\n2023-12-31 gift,-0.05"); std::vector<Row> rows; int bad = 0; for (std::string l; std::getline(file, l);) if (auto r = parse(l)) rows.push_back(*r); else ++bad; std::cout << rows.size() << ' ' << bad << ' ' << file.eof() << file.fail() << '\n';
  std::sort(rows.begin(), rows.end(), [](const Row& a, const Row& b) { return std::tie(a.when.y, a.when.m, a.when.d) < std::tie(b.when.y, b.when.m, b.when.d); }); std::cout << rule; for (auto& r : rows) std::cout << r.when << ' ' << std::left << std::setw(14) << r.what << std::right << std::setw(9) << money{r.cents} << '\n'; std::cout << rule << money{std::accumulate(rows.begin(), rows.end(), 0L, [](long s, auto& r) { return s + r.cents; })} << pad{3} << '\n';
  std::cout << std::hex << std::showbase << 255 << ' ' << std::oct << 8 << std::dec << std::noshowbase << ' ' << std::showpos << 5 << std::noshowpos << ' ' << std::setfill('*') << std::internal << std::setw(8) << -42 << std::setfill(' ') << ' ' << std::scientific << std::setprecision(3) << 12345.678 << ' ' << std::fixed << 0.5 << std::defaultfloat << ' ' << std::setprecision(6) << 1e20 << ' ' << 100000.0 << ' ' << 1234567.0 << '\n';
  std::istringstream in("12 abc 7 0x1f 077 1e3 true 9999999999"); int a = -1, b = -1; in >> a >> b; std::cout << a << b << in.fail() << in.good(); in.clear(); std::string w; in >> w >> b >> std::hex >> a; std::cout << w << b << ' ' << a; in >> std::oct >> a; std::cout << ' ' << a; double d; in >> std::dec >> d; bool t = false; in >> std::boolalpha >> t; std::cout << ' ' << d << t; in >> a; std::cout << ' ' << (a == std::numeric_limits<int>::max()) << in.fail() << in.eof() << '\n';
  std::ostringstream o; o << "abc" << 1 << 'x'; o.seekp(1); o << "ZZ"; std::cout << o.str() << o.tellp(); o.str(""); o << std::setw(5) << "r" << '|'; std::cout << o.str() << o.str().size() << '\n'; std::istringstream q("a,b;c"); std::string s1, s2; std::getline(q, s1, ','); std::getline(q, s2, ';'); char c = char(q.get()); std::cout << s1 << s2 << c << (q.get() == std::char_traits<char>::eof()) << q.eof(); q.clear(); q.seekg(2); q.get(c); q.unget(); std::cout << c << char(q.peek()) << q.tellg(); char buf[4]; q.read(buf, 2); std::cout << q.gcount() << std::string(buf, 2) << '\n';
  std::istringstream nums("1 2 3\n4 5\n\n6"); std::string line; std::vector<int> sums; while (std::getline(nums, line)) { std::istringstream ls(line); sums.push_back(std::accumulate(std::istream_iterator<int>(ls), std::istream_iterator<int>(), 0)); } for (int x : sums) std::cout << x << ' '; std::string all{std::istreambuf_iterator<char>(file.rdbuf()), {}}; std::cout << all.size() << '\n'; }
