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
int main(){priority_queue<int> q; q.push(3);q.push(9);q.push(5); while(!q.empty()){cout<<q.top();q.pop();} stack<int> s; s.push(1); s.push(2); cout<<s.top(); return 0;}
