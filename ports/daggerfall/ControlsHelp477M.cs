using UnityEngine;

// The controller layout, shown each time the app opens and with Select + R3.
// Any controller button or a tap closes it.
public class ControlsHelp477M : MonoBehaviour
{
    public static bool Visible;

    private const string Text =
        "CONTROLLER\n\n" +
        "Left stick\tMove (click L3: walk / run)\n" +
        "Right stick\tLook (click R3: centre the view)\n" +
        "R2\tAttack (hold and move the right stick for the swing)\n" +
        "L2\tCast a spell\n" +
        "A\tActivate: talk, open, pick up\n" +
        "B\tJump\n" +
        "X\tDraw / sheathe weapon\n" +
        "Y\tInventory\n" +
        "R1\tRecast last spell\n" +
        "L1\tCrouch\n" +
        "D-pad\tUp: map, Down: rest, Left: logbook, Right: travel map\n" +
        "Start\tPause menu\n" +
        "Select\tCharacter sheet\n" +
        "Select + R1 / L1\tQuicksave / quickload\n" +
        "Select + R3\tShow this screen again\n" +
        "Select + L3\tCRT look on / off\n\n" +
        "In menus: left stick moves the cursor, A clicks, Y right-clicks, B goes back.\n" +
        "Both controllers work at once. Touch the screen to bring back the on-screen controls.\n\n" +
        "Press any button or tap to close";

    private GUIStyle style;
    private GUIStyle backdrop;
    private Texture2D shade;

    [RuntimeInitializeOnLoadMethod(RuntimeInitializeLoadType.AfterSceneLoad)]
    private static void Create()
    {
        var go = new GameObject("ControlsHelp477M");
        DontDestroyOnLoad(go);
        go.AddComponent<ControlsHelp477M>();
        Visible = true;
    }

    public static void Show()
    {
        Visible = true;
    }

    public static void Close()
    {
        Visible = false;
    }

    private void OnGUI()
    {
        if (!Visible)
        {
            return;
        }

        if (style == null)
        {
            shade = new Texture2D(1, 1);
            shade.SetPixel(0, 0, new Color(0f, 0f, 0f, 0.85f));
            shade.Apply();
            backdrop = new GUIStyle { normal = { background = shade } };
            style = new GUIStyle(GUI.skin.label)
            {
                fontSize = Mathf.Max(14, Screen.height / 34),
                wordWrap = true,
                richText = false,
                alignment = TextAnchor.UpperLeft,
                normal = { textColor = Color.white }
            };
        }

        GUI.depth = -1000;
        GUI.Box(new Rect(0, 0, Screen.width, Screen.height), GUIContent.none, backdrop);
        var margin = Screen.height / 16f;
        var area = new Rect(margin, margin, Screen.width - 2 * margin, Screen.height - 2 * margin);
        GUI.Label(area, Text.Replace("\t", "  -  "), style);

        var e = Event.current;
        if (e.type == EventType.MouseDown)
        {
            Close();
            e.Use();
        }
    }
}
