// An ABI dependency probe, never executed as part of the qualified bootstrap.
struct Base { virtual ~Base() {} };
struct Derived : Base { int value=42; };
__attribute__((noinline)) static int cast_value(Base *p) { auto q=dynamic_cast<Derived*>(p); return q?q->value:0; }
__attribute__((noinline)) static void raise(int n) { throw n; }
extern "C" int umi_exception_probe(int n, Base *p) {
    try { if(n) raise(n); return cast_value(p); }
    catch(int x) { return x; }
}
