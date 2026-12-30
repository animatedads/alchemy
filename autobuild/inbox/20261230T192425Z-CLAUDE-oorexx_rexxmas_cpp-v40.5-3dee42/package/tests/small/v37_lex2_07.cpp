 using namespace std::chrono_literals;
int main(){ auto d = 5ms; auto h = 2h; auto m = 1.5min; auto u = 3us; auto n = 4ns; auto s = 6s; std::cout<<d.count()<<h.count()<<m.count()<<u.count()<<n.count()<<s.count(); return 0; }
