 int count() { thread_local int n = 0; return ++n; }
int main(){ std::cout << count() << count(); std::thread u([]{ std::cout << count(); }); u.join(); return 0; }
