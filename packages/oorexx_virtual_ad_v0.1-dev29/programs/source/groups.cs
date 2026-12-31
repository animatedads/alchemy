using System;
using System.DirectoryServices;
using System.DirectoryServices.AccountManagement;
// three ways to ask for the groups of somebody, and why they differ
class Groups
{
    static void Main(string[] args)
    {
        PrincipalContext domain = new PrincipalContext(ContextType.Domain);
        UserPrincipal u = UserPrincipal.FindByIdentity(domain, args[0]);
        foreach (Principal g in u.GetGroups()) Console.WriteLine("GetGroups: " + g.Name);
        foreach (Principal g in u.GetAuthorizationGroups()) Console.WriteLine("GetAuthorizationGroups: " + g.Name);
        DirectoryEntry e = new DirectoryEntry("LDAP://" + u.DistinguishedName);
        foreach (object dn in e.Properties["memberOf"]) Console.WriteLine("memberOf: " + dn);
    }
}
