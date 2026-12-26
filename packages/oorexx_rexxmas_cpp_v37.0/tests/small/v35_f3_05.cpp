 using namespace std::chrono; using namespace std::chrono_literals;
int main(){ auto d=90min; std::cout<<d<<" "<<2h<<" "<<1.5s<<" "<<15us<<" "<<10ns<<" "<<(1h+30min)<<" "<<(1s/4.0)<<" "<<-d<<" "<<3*5ms<<" "<<1h/15min<<" "<<(100s%60s); return 0; }
