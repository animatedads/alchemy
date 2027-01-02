using System;
using System.DirectoryServices.AccountManagement;
// the help desk: unlock, new password, into a group
class Desk
{
    static int Main(string[] args)
    {
        PrincipalContext domain = new PrincipalContext(ContextType.Domain);
        UserPrincipal user = UserPrincipal.FindByIdentity(domain, IdentityType.SamAccountName, args[1]);
        if (user == null) return 2;
        switch (args[0])
        {
            case "unlock": user.UnlockAccount(); break;
            case "password": user.SetPassword(args[2]); break;
            case "title": user.Description = args[2]; user.Save(); break;
            case "join":
                GroupPrincipal g = GroupPrincipal.FindByIdentity(domain, args[2]);
                g.Members.Add(user); g.Save(); break;
            default: return 3;
        }
        Console.WriteLine("done");
        return 0;
    }
}
