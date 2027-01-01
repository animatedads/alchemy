int main(){ std::queue<int> q; std::stack<int> s; std::priority_queue<int> pq; std::cout << noexcept(q.size()) << noexcept(q.empty()) << noexcept(s.size()) << noexcept(pq.empty()); return 0; }
