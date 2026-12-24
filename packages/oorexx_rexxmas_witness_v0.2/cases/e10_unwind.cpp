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
struct D{int n; D(int k):n(k){} ~D(){cout<<"d"<<n;}}; void f(){D a(1); D b(2); throw 5;} int main(){try{D c(3); f();}catch(int x){cout<<"x"<<x;} return 0;}
