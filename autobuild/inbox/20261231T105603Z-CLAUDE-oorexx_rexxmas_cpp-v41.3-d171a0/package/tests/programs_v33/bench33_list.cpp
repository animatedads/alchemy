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
struct N{int v;N*n;}; int main(){N*h=nullptr;for(int i=0;i<4;i++)h=new N{i,h};int s=0;for(N*p=h;p;p=p->n)s=s*10+p->v;std::cout<<s;while(h){N*t=h->n;delete h;h=t;}}
