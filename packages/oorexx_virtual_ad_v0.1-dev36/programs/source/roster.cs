using System;
using System.Collections.Generic;
using System.DirectoryServices;
// how many people are in each department
class Roster
{
    static int Main(string[] args)
    {
        Dictionary<string, int> count = new Dictionary<string, int>();
        List<string> names = new List<string>();
        foreach (SearchResult r in new DirectorySearcher("(objectCategory=person)").FindAll())
        {
            string d = r.Properties.Contains("department") ? (string)r.Properties["department"][0] : "none";
            if (!count.ContainsKey(d)) { count.Add(d, 0); names.Add(d); }
            count[d] = count[d] + 1;
        }
        foreach (string d in names) Console.WriteLine(d + ": " + count[d]);
        return names.Count;
    }
}
