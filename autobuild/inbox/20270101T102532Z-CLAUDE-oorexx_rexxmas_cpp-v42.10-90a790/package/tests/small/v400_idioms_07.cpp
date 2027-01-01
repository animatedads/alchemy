 class Account { int bal; public: explicit Account(int b) : bal(b) {} void withdraw(int x) { if (x > bal) throw std::runtime_error("insufficient: " + std::to_string(bal)); bal -= x; } };
int main(){ try { Account a(100); a.withdraw(30); a.withdraw(100); } catch (const std::runtime_error& e) { std::cout << e.what() << '\n'; } catch (...) { std::cout << "other\n"; } return 0; }
