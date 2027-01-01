using System;
using System.DirectoryServices;
using System.DirectoryServices.AccountManagement;
using System.Runtime.InteropServices;
// writes an office to everybody in a department; what goes wrong with one does not stop the others
class Tidy
{
    static int Main(string[] args)
    {
        int done = 0, refused = 0;
        try
        {
            DirectorySearcher s = new DirectorySearcher("(&(objectCategory=person)(department=" + args[0] + "))");
            foreach (SearchResult r in s.FindAll())
            {
                try
                {
                    using (DirectoryEntry e = r.GetDirectoryEntry())
                    {
                        e.Properties["physicalDeliveryOfficeName"].Value = args[1];
                        e.CommitChanges();
                        done++;
                    }
                }
                catch (UnauthorizedAccessException e) { refused++; Console.WriteLine(r.Path + ": " + e.Message); }
            }
        }
        catch (COMException e) { Console.WriteLine("error " + e.ErrorCode + ": " + e.Message); Console.WriteLine(e is DirectoryServicesCOMException); return 9; }
        Console.WriteLine("changed " + done + ", refused " + refused);
        return refused;
    }
}
