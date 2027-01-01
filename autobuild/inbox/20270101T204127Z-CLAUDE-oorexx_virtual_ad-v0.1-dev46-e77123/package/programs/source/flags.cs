using System;
using System.DirectoryServices;
// an account as LDAP has it; a second and third argument: bind with that name and password
class Flags
{
    static int Main(string[] args)
    {
        DirectoryEntry root = args.Length > 2 ? new DirectoryEntry("LDAP://shop.example", args[1], args[2]) : new DirectoryEntry();
        DirectorySearcher s = new DirectorySearcher(root, "(&(objectCategory=person)(sAMAccountName=" + args[0] + "))", new string[] { "cn" });
        SearchResult r = s.FindOne();
        if (r == null) { Console.WriteLine("nobody"); return 1; }
        if (!r.Properties.Contains("mail")) Console.WriteLine("mail was not loaded");
        DirectoryEntry e = r.GetDirectoryEntry();
        string name = (string)e.Properties["sAMAccountName"].Value;
        int uac = (int)e.Properties["userAccountControl"].Value;
        Console.WriteLine(name);
        Console.WriteLine((uac & 2) != 0 ? "disabled" : "enabled");
        Console.WriteLine(e.Parent.Name);
        return 0;
    }
}
