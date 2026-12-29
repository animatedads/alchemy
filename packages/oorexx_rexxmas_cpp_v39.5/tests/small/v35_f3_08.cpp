 using namespace std::chrono_literals;
int main(){ std::vector<std::chrono::milliseconds> v{30ms,10ms,1s}; std::sort(v.begin(),v.end()); for(auto x:v) std::cout<<x.count()<<" "; std::cout<<std::accumulate(v.begin(),v.end(),0ms).count()<<std::max(v[0],v[1]).count()<<std::chrono::milliseconds::zero().count(); return 0; }
