#include <iostream>
#include <vector>
#include <string>
#include <deque>
#include <list>
 int main(){ std::deque<int> d{1,2}; int&r=d[0]; int&s=d.back(); d.push_back(3); d.push_front(0); r=8; s=9; std::list<int> l{1,2}; auto it=l.begin(); l.push_back(3); std::cout<<d[1]<<d[2]<<*it<<"\n"; }
