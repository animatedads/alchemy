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
template<class K,class V>V get(const std::map<K,V>&m,const K&k,V d){auto it=m.find(k);return it==m.end()?d:it->second;} int main(){std::map<std::string,int>m{{"a",1},{"b",2}};std::cout<<get<std::string,int>(m,"b",7)<<get<std::string,int>(m,"z",7);}
