 struct C { int r; }; struct Rc { int w, h; }; struct Shape { int kind; union { C circ; Rc rect; }; }; int area(const Shape& s) { return s.kind == 1 ? 3 * s.circ.r * s.circ.r : s.rect.w * s.rect.h; }
int main(){ Shape s; s.kind = 1; s.circ = {2}; std::cout << area(s); s.kind = 2; s.rect = {3, 4}; std::cout << ' ' << area(s); return 0; }
