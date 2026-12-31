 #include <queue>
int main(){ std::priority_queue<int, std::vector<int>, std::greater<int>> q; for (int x : {5, 1, 4}) q.push(x); std::cout << q.top(); q.pop(); std::cout << q.top() << q.size(); std::deque<int> d{1,2}; d.push_front(0); std::stack<int> s; s.push(9); std::queue<int> u; u.push(8); std::cout << d[0] << s.top() << u.front() << '\n'; return 0; }
