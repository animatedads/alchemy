using System;
using System.DirectoryServices.AccountManagement;
class Whois
{
    static int Main(string[] args)
    {
        PrincipalContext domain = new PrincipalContext(ContextType.Domain);
        UserPrincipal user = args.Length > 0 ? UserPrincipal.FindByIdentity(domain, args[0]) : UserPrincipal.Current;
        if (user == null) { Console.WriteLine("nobody of that name"); return 2; }
        Console.WriteLine(user.SamAccountName + ": " + user.DisplayName + ", " + user.EmailAddress);
        Console.WriteLine(user.DistinguishedName);
        if (user.IsAccountLockedOut()) Console.WriteLine("locked out");
        if (args.Length < 2) return 0;
        GroupPrincipal group = GroupPrincipal.FindByIdentity(domain, args[1]);
        if (group == null) { Console.WriteLine("no group " + args[1]); return 3; }
        bool member = user.IsMemberOf(group);
        Console.WriteLine(member ? "a member of " + group.Name : "not a member of " + group.Name);
        return member ? 0 : 1;
    }
}
