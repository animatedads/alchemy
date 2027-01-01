using System;
using System.Security.Principal;
class Role
{
    static int Main(string[] args)
    {
        WindowsIdentity me = WindowsIdentity.GetCurrent();
        WindowsPrincipal roles = new WindowsPrincipal(me);
        Console.WriteLine(me.Name);
        foreach (string r in args) Console.WriteLine(roles.IsInRole(r) ? r + ": yes" : r + ": no");
        Console.WriteLine(roles.IsInRole(WindowsBuiltInRole.Administrator) ? "administrator here" : "no administrator here");
        return 0;
    }
}
