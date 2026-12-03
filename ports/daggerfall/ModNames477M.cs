using System.Text.RegularExpressions;

// Android builds of mods are often renamed ("Tome of Battle for Android", "weapon widget for
// android"), while the mods that need them still ask for the original name.
public static class ModNames477M
{
    static readonly Regex Android = new Regex(@"[\s\-_]*[\(\[]?\s*(for\s+)?android(\s+(build|version))?\s*[\)\]]?[\s\-_]*",
        RegexOptions.IgnoreCase);
    static readonly Regex Spaces = new Regex(@"[\s\-_]+");

    public static bool Same(string a, string b)
    {
        return a != null && b != null && Base(a) == Base(b);
    }

    static string Base(string name)
    {
        return Spaces.Replace(Android.Replace(name, " "), " ").Trim().ToLowerInvariant();
    }
}
