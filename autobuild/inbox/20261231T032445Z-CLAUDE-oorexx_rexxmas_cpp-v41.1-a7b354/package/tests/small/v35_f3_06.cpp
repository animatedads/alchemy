 using namespace std::chrono; using namespace std::chrono_literals;
int main(){ auto t=3725s; auto h=duration_cast<hours>(t); auto m=duration_cast<minutes>(t-h); auto s=t-h-m; std::cout<<h.count()<<":"<<m.count()<<":"<<s.count(); std::cout<<floor<minutes>(-90s).count()<<ceil<minutes>(90s).count()<<round<minutes>(90s).count(); return 0; }
