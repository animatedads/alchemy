 struct Shape { int kind; union { struct { int r; } circle; struct { int w, h; } rect; }; };
int main(){ Shape s; s.kind = 1; s.circle.r = 2; std::cout << s.circle.r << sizeof(Shape); s.kind = 2; s.rect.w = 5; s.rect.h = 6; std::cout << s.rect.w * s.rect.h << s.kind << '\n'; return 0; }
