#include <thread>
#include <iostream>
int main(){int x=0;std::thread a([&]{x=1;});std::thread b([&]{x=2;});a.join();b.join();std::cout<<"r";return 0;}
