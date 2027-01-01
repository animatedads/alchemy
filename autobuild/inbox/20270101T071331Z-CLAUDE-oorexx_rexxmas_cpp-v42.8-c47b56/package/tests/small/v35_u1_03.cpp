int main(){ std::ofstream out("toys.txt"); out<<"train"; out.close(); std::ifstream in("toys.txt"); std::string word; in>>word; std::cout<<word<<" "; return 0; }
