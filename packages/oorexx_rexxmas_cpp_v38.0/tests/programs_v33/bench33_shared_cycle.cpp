#include <iostream>
#include <string>
#include <vector>
#include <map>
#include <set>
#include <algorithm>
#include <memory>
#include <functional>
#include <stdexcept>
#include <sstream>
#include <utility>
struct N{std::shared_ptr<N>o;std::weak_ptr<N>w;~N(){std::cout<<"~";}}; int main(){{auto a=std::make_shared<N>(),b=std::make_shared<N>();a->o=b;b->w=a;std::cout<<a.use_count()<<b.use_count();}std::cout<<"end";}
