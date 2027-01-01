using System;
using System.DirectoryServices;
using System.DirectoryServices.AccountManagement;
// who is in a group, also through other groups; each error has its own number
class Audit
{
    static int Main(string[] args)
    {
        try
        {
            using (PrincipalContext domain = new PrincipalContext(ContextType.Domain))
            using (GroupPrincipal group = GroupPrincipal.FindByIdentity(domain, args[0]))
            {
                if (group == null) throw new ArgumentException("no group " + args[0]);
                int n = 0;
                foreach (Principal p in group.GetMembers(true))
                {
                    UserPrincipal u = p as UserPrincipal;
                    Console.WriteLine(p.SamAccountName + (u != null && u.IsAccountLockedOut() ? " (locked out)" : ""));
                    n++;
                }
                Console.WriteLine(n + " in " + group.Name);
                return 0;
            }
        }
        catch (PrincipalServerDownException e) { Console.WriteLine("no domain controller: " + e.Message); return 10; }
        catch (IndexOutOfRangeException) { Console.WriteLine("which group?"); return 11; }
        catch (ArgumentException e) { Console.WriteLine(e.Message); return 12; }
        finally { Console.WriteLine("done"); }
    }
}
