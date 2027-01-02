// own stream buffers: tee, counting, line prefix, reading from a generator
#include <array>
#include <cctype>
#include <iomanip>
#include <iostream>
#include <istream>
#include <ostream>
#include <sstream>
#include <streambuf>
#include <string>
#include <vector>
class TeeBuf : public std::streambuf { std::streambuf *a_, *b_; protected: int overflow(int c) override { if (c == EOF) return 0; int x = a_->sputc(char(c)), y = b_->sputc(char(c)); return x == EOF || y == EOF ? EOF : c; } int sync() override { return a_->pubsync() | b_->pubsync(); } public: TeeBuf(std::streambuf* a, std::streambuf* b) : a_(a), b_(b) {} };
class PrefixBuf : public std::streambuf { std::streambuf* out_; std::string p_; bool start_ = true; int n_ = 0; protected: int_type overflow(int_type c) override { if (c == traits_type::eof()) return traits_type::not_eof(c); if (start_) { std::string t = std::to_string(++n_) + p_; out_->sputn(t.data(), t.size()); start_ = false; } if (c == '\n') start_ = true; return out_->sputc(static_cast<char>(c)); } public: PrefixBuf(std::streambuf* o, std::string p) : out_(o), p_(std::move(p)) {} };
class RangeBuf : public std::streambuf { int i_, n_; std::array<char, 8> buf_{}; protected: int_type underflow() override { if (gptr() < egptr()) return traits_type::to_int_type(*gptr()); if (i_ > n_) return traits_type::eof(); std::string s = std::to_string(i_++) + ' '; std::copy(s.begin(), s.end(), buf_.begin()); setg(buf_.data(), buf_.data(), buf_.data() + s.size()); return traits_type::to_int_type(buf_[0]); } public: RangeBuf(int a, int b) : i_(a), n_(b) {} };
class CountBuf : public std::streambuf { std::size_t n_ = 0; protected: int overflow(int c) override { ++n_; return c; } std::streamsize xsputn(const char*, std::streamsize k) override { n_ += static_cast<std::size_t>(k); return k; } public: std::size_t count() const { return n_; } };
struct Redirect { std::ostream& s; std::streambuf* old; Redirect(std::ostream& o, std::streambuf* b) : s(o), old(o.rdbuf(b)) {} ~Redirect() { s.rdbuf(old); } };
int main() {
  std::ostringstream log; TeeBuf tee(std::cout.rdbuf(), log.rdbuf()); std::ostream both(&tee); both << "x=" << 42 << ' ' << std::setw(5) << 1.5 << '\n' << std::flush; std::cout << log.str().size() << '\n';
  PrefixBuf pre(std::cout.rdbuf(), "> "); std::ostream p(&pre); p << "one\ntwo " << std::hex << 255 << "\n\nlast" << std::endl; RangeBuf r(7, 12); std::istream in(&r); int sum = 0, k = 0; for (int x; in >> x; ++k) sum += x; std::cout << k << ' ' << sum << ' ' << in.eof() << '\n';
  CountBuf c; std::ostream null(&c); null << "hello " << 12345 << '!' << std::endl; std::cout << c.count() << null.good() << '\n'; std::ostringstream cap; { Redirect rd(std::cout, cap.rdbuf()); std::cout << "hidden " << 7; } std::cout << '[' << cap.str() << "]\n"; }
