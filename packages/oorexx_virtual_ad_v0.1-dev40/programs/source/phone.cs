using System;
using System.DirectoryServices;
class Phone
{
    static int Main(string[] args)
    {
        DirectoryEntry e = new DirectoryEntry("LDAP://" + args[0]);
        Console.Write("was: "); Console.WriteLine(e.Properties["telephoneNumber"].Value);
        e.Properties["telephoneNumber"].Value = args[1];
        e.CommitChanges();
        Console.Write("is: "); Console.WriteLine(e.Properties["telephoneNumber"].Value);
        return 0;
    }
}
