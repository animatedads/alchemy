using System;
using System.DirectoryServices.AccountManagement;
class Login
{
    static int Main(string[] args)
    {
        PrincipalContext domain = new PrincipalContext(ContextType.Domain, "shop.example");
        bool good = domain.ValidateCredentials(args[0], args[1]);
        Console.WriteLine(good ? "welcome" : "no");
        return good ? 0 : 1;
    }
}
