using System;
using System.IO;
using UnityEngine;

// Puts the game's logs (Player.log and Player-prev.log, one of which is the last run's, depending on
// whether the game has started a new one yet) in Download, where they can be read over USB:
// Android/data isn't, for files the app writes itself.
public static class LogExport477M
{
    [RuntimeInitializeOnLoadMethod(RuntimeInitializeLoadType.BeforeSceneLoad)]
    static void Export()
    {
        if (Application.platform != RuntimePlatform.Android)
            return;
        string dir = Path.Combine(Application.persistentDataPath, "DaggerfallUnity");
        Copy(Path.Combine(dir, "Player.log"), "Daggerfall Unity log.txt");
        Copy(Path.Combine(dir, "Player-prev.log"), "Daggerfall Unity log (before).txt");
    }

    static void Copy(string log, string name)
    {
        try
        {
            if (!File.Exists(log))
                return;
            byte[] bytes = File.ReadAllBytes(log);

            using (var player = new AndroidJavaClass("com.unity3d.player.UnityPlayer"))
            using (var activity = player.GetStatic<AndroidJavaObject>("currentActivity"))
            using (var resolver = activity.Call<AndroidJavaObject>("getContentResolver"))
            using (var downloads = new AndroidJavaClass("android.provider.MediaStore$Downloads"))
            using (var uri = downloads.GetStatic<AndroidJavaObject>("EXTERNAL_CONTENT_URI"))
            using (var values = new AndroidJavaObject("android.content.ContentValues"))
            {
                resolver.Call<int>("delete", uri, "_display_name=?", new string[] { name });
                values.Call("put", "_display_name", name);
                values.Call("put", "mime_type", "text/plain");
                values.Call("put", "relative_path", "Download/");
                using (var item = resolver.Call<AndroidJavaObject>("insert", uri, values))
                using (var stream = resolver.Call<AndroidJavaObject>("openOutputStream", item))
                {
                    stream.Call("write", (sbyte[])(Array)bytes);
                    stream.Call("close");
                }
            }
        }
        catch (Exception e)
        {
            Debug.LogException(e);
        }
    }
}
