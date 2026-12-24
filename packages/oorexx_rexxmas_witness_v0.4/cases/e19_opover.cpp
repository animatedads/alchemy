#include <iostream>
#include <vector>
#include <string>
#include <map>
#include <set>
#include <algorithm>
#include <memory>
#include <optional>
#include <functional>
#include <numeric>
#include <iomanip>
#include <stdexcept>
#include <queue>
#include <stack>
#include <sstream>
#include <bitset>
#include <variant>
using namespace std;
struct V{int x,y; V operator+(const V&o)const{return {x+o.x,y+o.y};} bool operator==(const V&o)const{return x==o.x&&y==o.y;}}; ostream&operator<<(ostream&o,const V&v){return o<<"("<<v.x<<","<<v.y<<")";} int main(){V a{1,2},b{3,4}; cout<<a+b<<(a==b); return 0;}
