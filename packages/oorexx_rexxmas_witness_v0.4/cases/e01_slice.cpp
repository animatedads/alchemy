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
struct A{int n=1; virtual int f(){return 1;} virtual ~A(){}}; struct B:A{int f()override{return 2;}}; int g(A a){return a.f();} int main(){B b; A a=b; A&r=b; cout<<a.f()<<r.f()<<g(b); return 0;}
