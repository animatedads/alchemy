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
enum class Tok { Num, Id, Op, LParen, RParen, End };
constexpr std::string_view name(Tok t) { switch (t) { case Tok::Num: return "num"; case Tok::Id: return "id"; case Tok::Op: return "op"; case Tok::LParen: return "("; case Tok::RParen: return ")"; case Tok::End: return "end"; } return "?"; }
struct Token { Tok type; std::string_view text; std::size_t pos; };
class Lexer { std::string_view src; std::size_t i = 0; template <class P> std::string_view take(P p) { std::size_t b = i; while (i < src.size() && p(static_cast<unsigned char>(src[i]))) ++i; return src.substr(b, i - b); } public: explicit Lexer(std::string_view s) : src(s) {} Token next() { take([](int c) { return std::isspace(c) != 0; }); std::size_t at = i; if (i == src.size()) return {Tok::End, {}, at}; char c = src[i]; if (std::isdigit(static_cast<unsigned char>(c))) return {Tok::Num, take([](int ch) { return std::isdigit(ch) || ch == '.'; }), at}; if (std::isalpha(static_cast<unsigned char>(c)) || c == '_') return {Tok::Id, take([](int ch) { return std::isalnum(ch) || ch == '_'; }), at}; ++i; switch (c) { case '(': return {Tok::LParen, src.substr(at, 1), at}; case ')': return {Tok::RParen, src.substr(at, 1), at}; case '+': case '-': case '*': case '/': return {Tok::Op, src.substr(at, 1), at}; default: throw std::domain_error("char " + std::string(1, c) + " at " + std::to_string(at)); } } };
int main() { for (std::string_view s : {"rate_1 * (12.5+x)", "3 $ 4"}) { Lexer lx(s); std::array<int, 6> n{}; try { for (Token t = lx.next();; t = lx.next()) { ++n[static_cast<std::size_t>(t.type)]; if (t.type == Tok::End) break; std::cout << name(t.type) << ':' << t.text << '@' << t.pos << ' '; } } catch (const std::domain_error& e) { std::cout << '[' << e.what() << "] "; } for (int k : n) std::cout << k; std::cout << '\n'; } }
