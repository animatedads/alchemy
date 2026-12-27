 using namespace std::chrono_literals; struct S{ using Ms=std::chrono::milliseconds; Ms now{0}; void go(Ms t){now=now+t;} };
int main(){ S s; s.go(1s); std::cout<<s.now.count(); return 0; }
