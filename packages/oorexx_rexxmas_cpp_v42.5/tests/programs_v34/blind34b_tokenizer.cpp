#include <iostream>
#include <string>
#include <vector>
#include <variant>
#include <map>
#include <stack>
enum class Tok { Num, Op, LParen, RParen, Ident };
struct Token { Tok type; std::string text; double num = 0; };
std::vector<Token> lex(const std::string& s) {
    std::vector<Token> out;
    for (std::size_t i = 0; i < s.size();) {
        char c = s[i];
        if (c == ' ') { ++i; continue; }
        if (c >= '0' && c <= '9') { std::size_t used = 0; double v = std::stod(s.substr(i), &used); out.push_back({Tok::Num, s.substr(i, used), v}); i += used; }
        else if ((c >= 'a' && c <= 'z') || c == '_') { std::string id; while (i < s.size() && ((s[i] >= 'a' && s[i] <= 'z') || s[i] == '_')) id += s[i++]; out.push_back(Token{Tok::Ident, id}); }
        else if (c == '(') { out.push_back({Tok::LParen, "("}); ++i; }
        else if (c == ')') { out.push_back({Tok::RParen, ")"}); ++i; }
        else { out.push_back({Tok::Op, std::string(1, c)}); ++i; }
    }
    return out;
}
int prec(const std::string& o) { static const std::map<std::string, int> p{{"+", 1}, {"-", 1}, {"*", 2}, {"/", 2}, {"^", 3}}; return p.at(o); }
std::vector<Token> rpn(const std::vector<Token>& in) {
    std::vector<Token> out; std::stack<Token> ops;
    for (const Token& t : in) switch (t.type) {
        case Tok::Num: case Tok::Ident: out.push_back(t); break;
        case Tok::Op: while (!ops.empty() && ops.top().type == Tok::Op && (prec(ops.top().text) > prec(t.text) || (prec(ops.top().text) == prec(t.text) && t.text != "^"))) { out.push_back(ops.top()); ops.pop(); } ops.push(t); break;
        case Tok::LParen: ops.push(t); break;
        case Tok::RParen: while (ops.top().type != Tok::LParen) { out.push_back(ops.top()); ops.pop(); } ops.pop(); break;
    }
    while (!ops.empty()) { out.push_back(ops.top()); ops.pop(); }
    return out;
}
double run(const std::vector<Token>& r, const std::map<std::string, double>& env) {
    std::stack<double, std::vector<double>> st;
    for (auto& t : r) { if (t.type == Tok::Num) st.push(t.num); else if (t.type == Tok::Ident) st.push(env.at(t.text)); else { double b = st.top(); st.pop(); double a = st.top(); st.pop(); switch (t.text[0]) { case '+': st.push(a + b); break; case '-': st.push(a - b); break; case '*': st.push(a * b); break; case '/': st.push(a / b); break; case '^': { double p = 1; for (int i = 0; i < b; ++i) p *= a; st.push(p); } } } }
    return st.top();
}
int main() { std::map<std::string, double> env{{"x", 2.5}, {"y_a", 4}}; for (std::string e : {"1 + 2 * 3", "(1 + 2) * 3 ^ 2", "x * y_a - 10 / 4", "2 ^ 3 ^ 2"}) { auto r = rpn(lex(e)); for (auto& t : r) std::cout << t.text << ' '; std::cout << "= " << run(r, env) << '\n'; } }
