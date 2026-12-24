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
int main(){int n=1; auto f=[n]()mutable{return ++n;}; cout<<f()<<f()<<n; auto g=[&n](int k){n+=k;}; g(5); cout<<n; function<int(int)> h=[&](int k){return k<2?1:k*h(k-1);}; cout<<h(5); return 0;}
