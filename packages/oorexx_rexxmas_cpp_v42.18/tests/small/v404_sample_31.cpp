 struct Money { int cents; Money operator+(Money o) const { return {cents + o.cents}; } auto operator<=>(const Money&) const = default; }; std::ostream& operator<<(std::ostream& o, Money m) { return o << m.cents / 100 << '.' << m.cents % 100; }
int main(){ Money a{150}, b{275}; std::cout << (a + b) << (a < b) << (a == Money{150}) << (b <=> a > 0) << '\n'; return 0; }
