using System;
using System.DirectoryServices;
// a common mistake: pwdLastSet has 64 bits
class Cast
{
    static int Main(string[] args)
    {
        DirectorySearcher s = new DirectorySearcher("(sAMAccountName=" + args[0] + ")");
        ResultPropertyValueCollection v = s.FindOne().Properties["pwdLastSet"];
        long good = (long)v[0];
        Console.WriteLine(good > 0L ? "it has a password" : "it has none");
        int bad = (int)v[0];
        Console.WriteLine(bad);
        return 0;
    }
}
