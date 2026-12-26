 struct S{ int x, y; static inline int count = 0; S(): S(0, 0){} S(int a): x(a), y(-1){ ++count; } S(int a, int b): x(a), y(b){ ++count; } int sum() const { return x + y; } };
int main(){ S a; S b(1); S c{2, 3}; S d = 4; S e = {5, 6}; S f = S(7); std::cout<<a.x<<a.y<<b.x<<c.y<<d.x<<e.y<<f.x<<S::count<<S(8, 9).sum(); return 0; }
