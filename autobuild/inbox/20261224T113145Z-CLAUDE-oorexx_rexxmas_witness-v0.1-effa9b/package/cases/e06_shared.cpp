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
struct N{int v; N(int x):v(x){} ~N(){cout<<"~"<<v;}}; int main(){shared_ptr<N> a=make_shared<N>(1); {auto b=a; cout<<a.use_count();} cout<<a.use_count(); weak_ptr<N> w=a; a.reset(); cout<<w.expired(); return 0;}
