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
struct T{int n; T(int k):n(k){cout<<"c";} T(const T&o):n(o.n){cout<<"C";} T&operator=(const T&o){n=o.n;cout<<"=";return *this;} ~T(){cout<<"d";}}; void f(T t){} int main(){T a(1); T b=a; b=a; f(b); return 0;}
