using System;
using System.DirectoryServices;
class Find
{
    static int Main(string[] args)
    {
        Console.WriteLine(Environment.UserDomainName + "\\" + Environment.UserName + " at " + Environment.MachineName);
        DirectorySearcher s = new DirectorySearcher(args[0]);
        s.PropertiesToLoad.Add(args[1]);
        SearchResultCollection all = s.FindAll();
        for (int i = 0; i < all.Count; i++)
        {
            SearchResult r = all[i];
            Console.WriteLine(r.Path);
            ResultPropertyValueCollection v = r.Properties[args[1]];
            for (int k = 0; k < v.Count; k++) Console.WriteLine(v[k]);
        }
        return all.Count;
    }
}
