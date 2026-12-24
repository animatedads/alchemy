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
template<class T> T mx(T a,T b){return a>b?a:b;} template<typename T,int N> struct Arr{T d[N]; int size(){return N;}}; int main(){Arr<int,4> a; a.d[2]=7; cout<<mx(3,4)<<mx(string("a"),string("b"))<<a.size()<<a.d[2]; return 0;}
