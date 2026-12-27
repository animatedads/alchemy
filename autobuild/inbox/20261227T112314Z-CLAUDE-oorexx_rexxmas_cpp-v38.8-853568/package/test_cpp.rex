/* test_cpp.rex - C++ interpreter tests, hypothetical and real snippets */
.local~asserts = 0
.local~failures = 0

call check "hello", '#include <iostream>' || "0a"x || -
  'int main() { std::cout << "Hello, Rexxmas!" << std::endl; return 0; }', -
  "Hello, Rexxmas!" || "0a"x

call check "arithmetic", -
  'int main() { int a = 7; int b = 2; std::cout << a / b << " " << a % b << " " << (double)a / b; return 0; }', -
  "3 1 3.5"

call check "fib", -
  'int fib(int n) { if (n < 2) return n; return fib(n-1) + fib(n-2); }' || -
  'int main() { std::cout << fib(15); return 0; }', "610"

call check "class", -
  'class Reindeer { public: std::string name; int speed;' || -
  ' Reindeer(std::string n, int s) { name = n; speed = s; }' || -
  ' int distance(int hours) { return speed * hours; } };' || -
  'int main() { Reindeer r("Dasher", 42); std::cout << r.name << " " << r.distance(3); return 0; }', -
  "Dasher 126"

call check "reference", -
  'void swap(int& a, int& b) { int t = a; a = b; b = t; }' || -
  'int main() { int x = 1; int y = 2; swap(x, y); std::cout << x << y; return 0; }', "21"

call check "pointer", -
  'int main() { int x = 5; int* p = &x; *p = 9; std::cout << x; return 0; }', "9"

call check "template", -
  'template <typename T> T twice(T v) { return v + v; }' || -
  'int main() { std::cout << twice(21) << " " << twice(1.5); return 0; }', "42 3"

call check "vector", -
  'int main() { std::vector<int> v; v.push_back(3); v.push_back(4);' || -
  ' int sum = 0; for (int x : v) sum += x;' || -
  ' std::cout << sum << " " << v.size() << " " << v[1]; return 0; }', "7 2 4"

call check "string", -
  'int main() { std::string s = "Rexx"; s += "mas";' || -
  ' std::cout << s << " " << s.length() << " " << s.substr(4); return 0; }', "Rexxmas 7 mas"

call check "switch", -
  'int main() { int n = 2; switch (n) { case 1: std::cout << "one"; break;' || -
  ' case 2: std::cout << "two"; break; default: std::cout << "many"; } return 0; }', "two"

call check "namespace", -
  'namespace santa { int gifts() { return 25; } }' || -
  'int main() { std::cout << santa::gifts(); return 0; }', "25"

call check "overload", -
  'int f(int a) { return a + 1; } int f(int a, int b) { return a + b; }' || -
  'int main() { std::cout << f(1) << " " << f(1, 2); return 0; }', "2 3"

call check "cin", -
  'int main() { int n; std::cin >> n; std::cout << n * 2; return 0; }', "42", "21"

call checkError "divzero", 'int main() { int x = 1 / 0; return x; }', "division by zero"
call checkError "oob", 'int main() { std::vector<int> v; v.push_back(1); return v[5]; }', "out of bounds"
call checkError "nullderef", 'int main() { int* p = nullptr; return *p; }', "null pointer"

call check "exceptions", -
  'int risky(int n) { if (n < 0) throw std::string("negative"); return n * 2; }' || -
  'int main() { try { std::cout << risky(21) << " "; std::cout << risky(-1); }' || -
  ' catch (std::string e) { std::cout << "caught " << e; } return 0; }', "42 caught negative"
call check "inheritance-operator-lambda-raii", -
  'class Animal { public: std::string name; Animal() { name = "animal"; } };' || -
  'class Dog : public Animal { public: Dog() { name = "dog"; } };' || -
  'class Vec { public: int x; Vec(int v) { x = v; } Vec operator+(Vec o) { return Vec(x + o.x); } };' || -
  'class Guard { public: ~Guard() { std::cout << "released "; } };' || -
  'int main() { Dog d; std::cout << d.name << " "; Vec a(20); Vec b(22); Vec c = a + b;' || -
  ' std::cout << c.x << " "; int base = 40; auto add = [base](int v) { return base + v; };' || -
  ' std::cout << add(2) << " "; { Guard g; std::cout << "held "; } std::cout << "done"; return 0; }', -
  "dog 42 42 held released done"
call checkError "overflow", 'int main() { int x = 2147483647; return x + 1; }', "overflow"
call checkError "uninitialized", 'int main() { int x; return x; }', "uninitialized"
call checkError "dangling", 'int main() { int *p = 0; { int x = 3; p = &x; } return *p; }', "dangling"

call check "stl-map-set-sort-unique", -
  'class Elf { public: int toys; Elf(int t) { toys = t; } };' || -
  'int main() { std::map<std::string, int> stock; stock["train"] = 3; stock["doll"] = 5; stock["train"] += 2;' || -
  ' std::cout << stock["train"] << " " << stock.size() << " ";' || -
  ' std::set<int> seen; seen.insert(7); seen.insert(7); seen.insert(9); std::cout << seen.size() << " ";' || -
  ' std::vector<int> v; v.push_back(30); v.push_back(10); v.push_back(20); std::sort(v.begin(), v.end());' || -
  ' std::cout << v[0] << v[1] << v[2] << " "; auto elf = std::make_unique<Elf>(42); std::cout << elf->toys; return 0; }', -
  "5 2 2 102030 42"

call check "class-template-thread-mutex-stringstream", -
  'template <typename T> class Box { public: T value; Box(T v) { value = v; } T get() { return value; } };' || -
  'int main() { Box<int> b(42); std::cout << b.get() << " "; std::stringstream ss; ss << "toys=" << 25;' || -
  ' std::cout << ss.str() << " "; std::mutex m; int shared = 0;' || -
  ' std::thread t([&shared, &m]() { m.lock(); shared += 10; m.unlock(); }); t.join();' || -
  ' std::cout << shared; return 0; }', "42 toys=25 10"
call checkError "deadlock", -
  'int main() { std::mutex m; m.lock(); m.lock(); return 0; }', "deadlock refused"

call checkError "format-n", 'int main() { printf("%n"); return 0; }', "format-string"
call checkError "strcpy", 'int main() { char b[4]; strcpy(b, "x"); return 0; }', "unbounded"
call checkError "double-free", 'int main() { void *p = malloc(8); free(p); free(p); return 0; }', "double free"
call checkError "use-after-free", 'int main() { int *p = malloc(4); free(p); return *p; }', "dangling"
call checkError "shift-ub", 'int main() { return 1 << 40; }', "shift"
call checkError "stack-overflow", 'int f(int n) { return f(n+1); } int main() { return f(0); }', "stack overflow"

call check "claude-vector-copy", -
  'int main() { std::vector<int> a; a.push_back(1); std::vector<int> b = a; b[0] = 9; std::cout << a[0]; return 0; }', "1"
call check "claude-unsigned", -
  'int main() { unsigned int u = 0; u = u - 1; std::cout << (u > 5) << " " << u; return 0; }', "1 4294967295"
call check "claude-double-binary", -
  'int main() { double d = 0; for (int i = 0; i < 10; i++) d += 0.1; std::cout << (d == 1.0); return 0; }', "0"
call check "claude-exponent", 'int main() { std::cout << 1e10; return 0; }', "1e+10"
call check "claude-dtor-reverse", -
  'struct T { int n; T(int k): n(k) {} ~T() { std::cout << "d" << n; } };' || -
  'int main() { T a(1); T b(2); return 0; }', "d2d1"
call checkError "claude-neg-overflow", 'int main() { int a = -2147483647 - 1; return -a; }', "overflow"
call checkError "claude-missing-return", 'int f(int a) { if (a) return 1; } int main() { return f(0); }', "missing return"
call checkError "claude-ref-dangle", -
  'int main() { std::vector<int> v; v.push_back(1); int &r = v[0]; v.push_back(2); return r; }', "expired"
call check "claude-virtual-temporary-bitwise", -
  'struct Base { virtual int f() { return 1; } int g() { return f() * 10; } };' || -
  'struct Derived : public Base { int f() { return 2; } };' || -
  'struct Pair { int y; }; Pair mk(int v) { Pair p; p.y = v; return p; }' || -
  'int main() { Derived d; std::cout << d.g() << " " << mk(3).y << " " << (6 & 3) << (6 | 3) << (6 ^ 3); return 0; }', "20 3 275"

call check "multidim-longlong-forcomma-override", -
  'struct Base { virtual int f() { return 1; } };' || -
  'struct Derived : public Base { int f() override { return 2; } };' || -
  'int main() { int a[2][3] = {{1,2,3},{4,5,6}}; long long big = 5000000000;' || -
  ' int total = 0; for (int i = 0, j = 10; i < 3; i++, j--) total += i + j;' || -
  ' Derived d; std::cout << a[1][2] << " " << big << " " << total << " " << d.f(); return 0; }', -
  "6 5000000000 30 2"

call check "optional-pair-tuple", -
  'std::optional<int> maybe(bool yes) { if (yes) return 42; return std::nullopt; }' || -
  'int main() { auto a = maybe(true); auto b = maybe(false);' || -
  ' std::cout << a.value() << " " << b.has_value() << " ";' || -
  ' auto p = std::make_pair(20, 22); std::cout << p.first + p.second << " ";' || -
  ' auto t = std::make_tuple(1, 2, 3); std::cout << std::get<2>(t); return 0; }', "42 0 42 3"
call checkError "bad-optional", -
  'int main() { std::optional<int> o; return o.value(); }', "bad_optional_access"

call check "enum-typedef-static-narrowing", -
  'enum class Colour { Red = 1, Green = 2 }; typedef int Toys; using Count = int;' || -
  'int counter() { static int n = 0; n++; return n; } int global = 10;' || -
  'int main() { unsigned char c = 200; c += 100; short s = 32767; s += 1;' || -
  ' Toys t = 42; Count k = 1;' || -
  ' std::cout << (int)c << " " << s << " " << t + k << " ";' || -
  ' std::cout << counter() << counter() << counter() << " " << global << " ";' || -
  ' Colour col = Colour::Green; std::cout << (col == Colour::Green); return 0; }', -
  "44 -32768 43 123 10 1"

call check "big-delivery-1", '#include <iostream>' || '0a'x || '#include <vector>' || '0a'x || '#include <algorithm>' || '0a'x || '#include <numeric>' || '0a'x || '#include <unordered_map>' || '0a'x || '#include <deque>' || '0a'x || '#include <functional>' || '0a'x || '#include <variant>' || '0a'x || '#include <any>' || '0a'x || '#include <fstream>' || '0a'x || '#include <cassert>' || '0a'x || 'constexpr int square(int n) { return n * n; }' || '0a'x || 'struct Counter { static int count; Counter() { count++; } };' || '0a'x || 'int Counter::count = 0;' || '0a'x || 'union U { int i; float f; };' || '0a'x || 'int main() {' || '0a'x || '  std::vector<int> v = {5, 3, 8, 1};' || '0a'x || '  std::sort(v.begin(), v.end(), [](int a, int b) { return a > b; });' || '0a'x || '  std::cout << v[0] << v[3] << " ";' || '0a'x || '  std::cout << std::accumulate(v.begin(), v.end(), 0) << " ";' || '0a'x || '  std::cout << std::count(v.begin(), v.end(), 3) << " ";' || '0a'x || '  std::unordered_map<std::string, int> m;' || '0a'x || '  m["a"] = 1; m["b"] = 2;' || '0a'x || '  std::cout << m["a"] + m["b"] << " ";' || '0a'x || '  std::deque<int> dq;' || '0a'x || '  dq.push_back(2); dq.push_front(1); dq.push_back(3);' || '0a'x || '  std::cout << dq.front() << dq.back() << dq.size() << " ";' || '0a'x || '  std::function<int(int)> f = [](int x) { return x * 2; };' || '0a'x || '  std::cout << f(21) << " ";' || '0a'x || '  std::variant<int, std::string> var = 42;' || '0a'x || '  std::cout << std::get<int>(var) << " ";' || '0a'x || '  std::any anything = 7;' || '0a'x || '  std::cout << std::any_cast<int>(anything) << " ";' || '0a'x || '  auto [x, y] = std::make_pair(20, 22);' || '0a'x || '  std::cout << x + y << " ";' || '0a'x || '  if (int z = square(6); z > 30) std::cout << z << " ";' || '0a'x || '  Counter c1; Counter c2;' || '0a'x || '  std::cout << Counter::count << " ";' || '0a'x || '  U u; u.i = 1065353216;' || '0a'x || '  std::cout << u.f << " ";' || '0a'x || '  assert(1 == 1);' || '0a'x || '  goto done;' || '0a'x || '  std::cout << "never";' || '0a'x || '  done:' || '0a'x || '  std::cout << "end";' || '0a'x || '  return 0;' || '0a'x || '}' || '0a'x || '', "81 17 1 3 133 42 42 7 42 36 2 1 end"
call check "big-delivery-2", '#include <iostream>' || '0a'x || '#include <vector>' || '0a'x || '#include <algorithm>' || '0a'x || '#include <fstream>' || '0a'x || '#include <chrono>' || '0a'x || '#include <filesystem>' || '0a'x || 'int main() {' || '0a'x || '  std::vector<int> v = {1, 2, 3, 4};' || '0a'x || '  std::vector<int> w;' || '0a'x || '  std::transform(v.begin(), v.end(), std::back_inserter(w), [](int x) { return x * x; });' || '0a'x || '  std::cout << w[3] << " ";' || '0a'x || '  auto it = std::find_if(v.begin(), v.end(), [](int x) { return x > 2; });' || '0a'x || '  std::cout << *it << " ";' || '0a'x || '  std::ofstream out("toys.txt");' || '0a'x || '  out << "train";' || '0a'x || '  out.close();' || '0a'x || '  std::ifstream in("toys.txt");' || '0a'x || '  std::string word;' || '0a'x || '  in >> word;' || '0a'x || '  std::cout << word << " ";' || '0a'x || '  std::cout << std::filesystem::exists("toys.txt") << " ";' || '0a'x || '  auto start = std::chrono::steady_clock::now();' || '0a'x || '  auto end = std::chrono::steady_clock::now();' || '0a'x || '  std::cout << (end >= start);' || '0a'x || '  return 0;' || '0a'x || '}' || '0a'x || '', "16 3 train 1 1"

call check "big-delivery-3", '#include <iostream>' || '0a'x || '#include <iomanip>' || '0a'x || '#include <queue>' || '0a'x || '#include <stack>' || '0a'x || '#include <bitset>' || '0a'x || '#include <complex>' || '0a'x || '#include <future>' || '0a'x || '#include <regex>' || '0a'x || '#include <memory>' || '0a'x || '#include <string>' || '0a'x || 'struct Base { virtual ~Base() {} };' || '0a'x || 'struct Derived : public Base { int x = 42; };' || '0a'x || 'struct Box {' || '0a'x || '  int v;' || '0a'x || '  Box(int n) : v(n) {}' || '0a'x || '  int operator[](int i) { return v + i; }' || '0a'x || '  int operator()() { return v * 2; }' || '0a'x || '  Box& operator++() { v++; return *this; }' || '0a'x || '};' || '0a'x || 'int main() {' || '0a'x || '  std::cout << std::setw(5) << 42 << "|" << std::setprecision(3) << std::fixed << 3.14159 << " ";' || '0a'x || '  std::priority_queue<int> pq;' || '0a'x || '  pq.push(3); pq.push(9); pq.push(5);' || '0a'x || '  std::cout << pq.top() << " "; pq.pop(); std::cout << pq.top() << " ";' || '0a'x || '  std::stack<int> st; st.push(1); st.push(2);' || '0a'x || '  std::cout << st.top() << " "; st.pop(); std::cout << st.top() << " ";' || '0a'x || '  std::bitset<8> bits(5);' || '0a'x || '  std::cout << bits << " " << bits.count() << " ";' || '0a'x || '  std::complex<double> z(3, 4);' || '0a'x || '  std::cout << std::abs(z) << " ";' || '0a'x || '  auto fut = std::async([]() { return 42; });' || '0a'x || '  std::cout << fut.get() << " ";' || '0a'x || '  std::regex re("[0-9]+");' || '0a'x || '  std::cout << std::regex_match("12345", re) << std::regex_match("abc", re) << " ";' || '0a'x || '  auto ptr = std::make_unique<int>(7);' || '0a'x || '  std::cout << *ptr.get() << " ";' || '0a'x || '  ptr.reset(new int(8));' || '0a'x || '  std::cout << *ptr << " ";' || '0a'x || '  Base* b = new Derived();' || '0a'x || '  Derived* d = dynamic_cast<Derived*>(b);' || '0a'x || '  std::cout << d->x << " " << (typeid(*b) == typeid(Derived)) << " ";' || '0a'x || '  Box box(10);' || '0a'x || '  std::cout << box[5] << " " << box() << " ";' || '0a'x || '  ++box;' || '0a'x || '  std::cout << box.v;' || '0a'x || '  return 0;' || '0a'x || '}' || '0a'x || '', "   42|3.142 9 5 2 1 00000101 2 5.000 42 10 7 8 42 1 15 20 11"

call check "modern-cpp", 'constexpr int square(int x){return x*x;} template<typename... Args> auto sumAll(Args... args){return (args + ...);} int main(){static_assert(square(4)==16,"s"); std::array<int,3> a={1,2,3}; std::string_view sv="hello"; std::vector<int> v={5,6,7}; std::vector<int> w=std::move(v); auto add=[](auto p,auto q){return p+q;}; std::cout<<square(5)<<" "<<sumAll(1,2,3,4)<<" "<<a[1]<<" "<<sv.size()<<" "<<w.size()<<" "<<add(2,3); return 0;}', "25 10 2 5 3 5"
call check "modern2", 'struct Point{int x;int y;}; template<integral T> T twice(T v){return v*2;} int main(){Point p={.x=3,.y=4}; auto cmp=p.x<=>p.y; std::vector<int> v={1,2,3,4}; std::span<int> s=v; std::expected<int,std::string> e=42; std::cout<<p.x+p.y<<" "<<(cmp<0)<<" "<<twice(21)<<" "<<s.size()<<" "<<s[2]<<" "<<e.value()<<" "<<std::format("v={}",7); return 0;}', "7 1 42 4 3 42 v=7"
call check "ranges-coroutine", 'std::generator<int> numbers(){co_yield 1;co_yield 2;co_yield 3;} int main(){std::vector<int> v={1,2,3,4,5,6}; auto evens=v|std::views::filter([](int x){return x%2==0;})|std::views::transform([](int x){return x*10;}); int total=0; for(int x:evens) total+=x; for(int x:numbers()) total+=x; std::cout<<total<<" "<<std::ranges::distance(evens); return 0;}', "126 3"
call check "modern3", 'struct Counter{int n=0; int bump(this Counter& self){return ++self.n;}}; consteval int answer(){return 42;} int main(){Counter c; std::vector<int> v={3,1,4,1,5}; std::ranges::sort(v); std::print("{} {} {} ",c.bump(),answer(),v[0]); std::print("{}",v.back()); return 0;}', "1 42 1 5"
call check "monadic-mdspan", 'int main(){std::optional<int> o=21; auto d=o.transform([](int x){return x*2;}); std::expected<int,int> e=10; auto c=e.and_then([](int x){return expected<int,int>(x+5);}); std::vector<int> data={1,2,3,4,5,6}; std::mdspan<int,std::extents<int,2,3>> grid(data.data(),2,3); std::inplace_vector<int,3> v; v.push_back(10); v.push_back(20); std::cout<<d.value()<<" "<<c.value()<<" "<<grid[1,2]<<" "<<v.size(); return 0;}', "42 15 6 2"
call check "attributes-flatmap", '[[nodiscard]] int compute(){return 42;} int main(){std::flat_map<std::string,int> s; s["rexx"]=10; s["cpp"]=32; std::cout<<compute()<<" "<<s["cpp"]+s["rexx"]<<" "<<s.size(); return 0;}', "42 42 2"
call check "hive-simd", 'int main(){std::hive<int> h; h.insert(10); h.insert(20); h.insert(12); int total=0; for(int x:h) total+=x; std::simd<int> a={1,2,3,4}; std::simd<int> b={10,20,30,40}; std::simd<int> c=a+b; std::cout<<total<<" "<<h.size()<<" "<<c[2]<<" "<<c.size(); return 0;}', "42 3 33 4"
call check "floating-point", 'int main(){double s=0; for(int i=0;i<10;i++) s+=0.1; printf("%f %.17g %d\n",s,s,s==1.0); float f=0.1f; printf("%.17g\n",(double)f); std::cout<<(1.0/0.0)<<" "<<std::isnan(std::sqrt(-1.0)); return 0;}', "1.000000 0.99999999999999989 0" || "0a"x || "0.10000000149011612" || "0a"x || "inf 1"
call check "claude-defects", 'struct T{int n; T(int k){n=k;} T(const T&o){n=o.n;std::cout<<"copy";}}; struct A{int f(){return 1;} ~A(){std::cout<<"a";}}; struct B:A{int f(){return 2;} ~B(){std::cout<<"b";}}; int main(){unsigned long u=0; u=u-1; std::cout<<u<<" "; unsigned v=3; std::cout<<(v-4)<<" "; char c=97; c+=1; std::cout<<c<<" "; T a(1); T b=a; std::cout<<b.n<<" "; B bb; A*p=&bb; std::cout<<p->f()<<" "; int i=1; i=i++ + 1; std::cout<<i<<std::endl; return 0;}', "18446744073709551615 4294967295 b copy1 1 2" || "0a"x || "ba"
call check "claude-refused-right", 'int f(int x=42){return x;} struct T{int n; T& operator=(const T&o){n=o.n; std::cout<<"assign"; return *this;}}; template<int N> int g(){return N;} int main(){const T t{1}; std::map<int,int> m; m[1]=2; int total=f()+g<3>(); for(auto p:m) total+=p.second; int n=0; auto lam=[n]() mutable {return ++n;}; total+=lam()+lam(); T a; T b; a.n=total; b=a; std::cout<<b.n; return 0;}', "assign50"
call checkError "dangling-reference", 'int& f(){int x=42; return x;} int main(){std::cout<<f(); return 0;}', "dangling reference"
call check "ranges-views", 'int main(){std::vector<int> v{1,2,3,4}; int s=0; for(int x: v | std::views::take(2)) s+=x; for(int x: v | std::views::drop(2)) s+=x; for(int x: std::views::iota(1,5)) s+=x; for(auto [i,x]: v | std::views::enumerate) s+=i; for(int x: v | std::views::reverse) s+=x; std::cout<<s; return 0;}', "36"
call check "modern-lib", 'int main(){std::string s="hello"; std::map<int,int> m; m[1]=2; std::vector<int> v{1,2,3,2}; std::erase(v,2); std::cout<<s.contains("ell")<<m.contains(1)<<v.size()<<std::gcd(12,18)<<std::lcm(4,6); return 0;}', "112612"
call check "big-library", 'int main(){  std::string s="hi"; s.append("!"); s.insert(0,">"); std::cout<<s<<" ";  std::vector<int> v{1,3}; v.insert(v.begin()+1,2); std::cout<<v[1]<<v.at(2)<<" ";  std::map<int,int> m; m.insert({1,42}); std::cout<<m.at(1)<<" ";  std::atomic<int> a{1}; std::cout<<a.fetch_add(2)<<a.load()<<" ";  auto p=std::make_shared<int>(42); auto q=p; std::cout<<p.use_count()<<*q<<" ";  std::variant<int,std::string> var=42; std::cout<<std::holds_alternative<int>(var)<<" ";  std::array<int,3> arr{1,2,3}; arr.fill(7); std::cout<<arr[0]<<" ";  std::bitset<4> b{5}; b.set(1); std::cout<<b.count()<<" ";  std::complex<double> c{3,4}; std::cout<<std::abs(c)<<" ";  std::list<int> l{1,2,3}; l.push_front(0); std::cout<<l.size()<<" ";  std::unordered_set<int> us; us.insert(2); std::cout<<us.contains(2)<<" ";  std::vector<int> w{5,6,7}; auto it=std::find(w.begin(),w.end(),6); std::cout<<*it<<" ";  std::cout<<std::accumulate(w.begin(),w.end(),0)<<" "<<std::clamp(15,0,10);  return 0; } ', ">hi! 23 42 13 242 1 7 3 5 4 1 6 18 10"
say .local~asserts "asserts," .local~failures "failures"
if .local~failures > 0 then exit 1
exit 0

::routine check
  use arg label, source, expected, input
  if input~identityHash = .nil~identityHash then input = ""
  .local~asserts += 1
  engine = .CppEngine~new
  signal on syntax name checkFailed
  engine~run(source, input)
  signal off syntax
  if engine~output \= expected then do
    .local~failures += 1
    say "FAIL" label "got [" || engine~output || "] expected [" || expected || "]"
  end
  else say "ok" label
  return
  checkFailed:
    .local~failures += 1
    say "FAIL" label "error" condition("O")~message
    return

::routine checkError
  use strict arg label, source, fragment
  .local~asserts += 1
  engine = .CppEngine~new
  signal on syntax name expectedError
  engine~run(source)
  signal off syntax
  .local~failures += 1
  say "FAIL" label "no error raised"
  return
  expectedError:
    if pos(fragment, condition("O")~message) = 0 then do
      .local~failures += 1
      say "FAIL" label "wrong error" condition("O")~message
    end
    else say "ok" label "(refused:" fragment || ")"
    return

::requires "src/CppInterpreter.cls"
