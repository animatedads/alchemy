 using namespace std::literals;
int main(){ std::chrono::minutes m{90}; std::cout<<std::chrono::duration_cast<std::chrono::hours>(m).count()<<std::chrono::seconds(m).count(); std::chrono::duration<double> d=1500ms; std::cout<<d.count(); return 0; }
