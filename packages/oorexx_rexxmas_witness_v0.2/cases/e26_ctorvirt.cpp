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
struct A{A(){f();} virtual void f(){cout<<"A";} virtual ~A(){f();}}; struct B:A{void f()override{cout<<"B";} ~B(){cout<<"b";}}; int main(){A*p=new B; p->f(); delete p; return 0;}
