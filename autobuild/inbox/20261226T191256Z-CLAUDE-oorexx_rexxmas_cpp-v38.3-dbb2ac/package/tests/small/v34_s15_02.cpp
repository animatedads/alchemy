using Fn=std::function<double(double)>;
int main(){ Fn f=[](double x){ return x-0.3; }; double a=0,b=1,fa=f(a); int n=0; while(b-a>1e-3&&n<30){ double m=(a+b)/2; (fa*f(m)<=0?b:a)=m; ++n; } std::cout<<n<<" "<<a; std::cout<<std::cos(1.0)-1<<std::isnan(std::numeric_limits<double>::quiet_NaN()); return 0; }
