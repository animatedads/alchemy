int main(){ std::priority_queue<int,std::vector<int>,std::greater<int>> q; for(int x:{5,1,4}) q.push(x); while(!q.empty()){ std::cout<<q.top(); q.pop(); } return 0; }
