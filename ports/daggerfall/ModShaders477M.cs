using UnityEngine;

// Mods built for Windows carry only Direct3D shaders; the game's own shader of the same name
// (or Standard) draws their models and materials instead.
public static class ModShaders477M
{
    public static T Fix<T>(T asset) where T : Object
    {
        GameObject go = asset as GameObject;
        if (go)
        {
            foreach (Renderer r in go.GetComponentsInChildren<Renderer>(true))
                foreach (Material m in r.sharedMaterials)
                    FixMaterial(m);
            return asset;
        }

        Material material = asset as Material;
        if (material)
        {
            FixMaterial(material);
            return asset;
        }

        Shader shader = asset as Shader;
        if (shader && !shader.isSupported)
        {
            Shader own = Shader.Find(shader.name);
            if (own && own.isSupported)
                return own as T;
        }
        return asset;
    }

    static void FixMaterial(Material m)
    {
        if (!m || !m.shader || m.shader.isSupported)
            return;
        Shader own = Shader.Find(m.shader.name);
        if (!own || !own.isSupported)
            own = Shader.Find("Standard");
        if (own)
        {
            int queue = m.renderQueue;
            m.shader = own;
            m.renderQueue = queue;
        }
    }
}
