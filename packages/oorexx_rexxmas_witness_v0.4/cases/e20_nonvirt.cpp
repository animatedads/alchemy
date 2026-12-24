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
struct A{int f(){return 1;}}; struct B:A{int f(){return 2;}}; int main(){B b; A*p=&b; cout<<p->f()<<b.f(); return 0;}
