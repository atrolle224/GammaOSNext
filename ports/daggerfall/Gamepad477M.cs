using System;
using System.Collections.Generic;
using DaggerfallWorkshop.Game;
using UnityEngine;
using UnityEngine.InputSystem;
using UnityEngine.InputSystem.Controls;
using UnityEngine.InputSystem.Utilities;

// Controller play for the RG477M. Every connected controller plays at once (the built-in one
// and a Bluetooth pad). The sticks move and look through Daggerfall Unity's own controller
// support; the buttons press game actions by holding their bound keys, the way the on-screen
// buttons do, so they keep working whatever keys those actions are bound to.
// Touching the screen hands control back to the on-screen controls.
public class Gamepad477M : MonoBehaviour
{
    public static bool Active { get; private set; }

    private readonly HashSet<KeyCode> held = new HashSet<KeyCode>();
    private readonly HashSet<KeyCode> want = new HashSet<KeyCode>();

    [RuntimeInitializeOnLoadMethod(RuntimeInitializeLoadType.AfterSceneLoad)]
    private static void Create()
    {
        var go = new GameObject("Gamepad477M");
        DontDestroyOnLoad(go);
        go.AddComponent<Gamepad477M>();
    }

    private void Update()
    {
        want.Clear();
        var pads = Gamepad.all;

        if (ControlsHelp477M.Visible)
        {
            if (pads.Count > 0 && AnyButtonPressed(pads))
            {
                ControlsHelp477M.Close();
            }
            Apply();
            return;
        }
        if (pads.Count == 0)
        {
            Active = false;
            Apply();
            return;
        }
        if (Input.touchCount > 0)
        {
            Active = false;
        }
        else if (!Active && (AnyButtonPressed(pads) || Strongest(pads, p => p.leftStick.ReadValue()) > 0.3f
                             || Strongest(pads, p => p.rightStick.ReadValue()) > 0.3f))
        {
            Active = true;
        }
        if (!Active || InputManager.Instance == null)
        {
            Apply();
            return;
        }

        var select = Held(pads, p => p.selectButton);
        // Select starts combos, so on its own it acts when let go
        if (select && (Held(pads, p => p.leftShoulder) || Held(pads, p => p.rightShoulder)
                       || Held(pads, p => p.leftStickButton) || Held(pads, p => p.rightStickButton)))
        {
            selectCombo = true;
        }
        var selectAlone = Released(pads, p => p.selectButton) && !selectCombo;
        if (!select)
        {
            selectCombo = false;
        }
        if (select && Pressed(pads, p => p.leftStickButton))
        {
            CrtOverlay477M.Toggle();
        }
        else if (select && Pressed(pads, p => p.rightStickButton))
        {
            ControlsHelp477M.Show();
        }
        else if (GameManager.Instance != null && GameManager.IsGamePaused)
        {
            Menus(pads);
        }
        else
        {
            Play(pads, select, selectAlone);
        }
        Apply();
    }

    // menus: DFU moves its cursor with the left stick; A clicks, Y right-clicks, B backs out
    private void Menus(ReadOnlyArray<Gamepad> pads)
    {
        var input = InputManager.Instance;
        Ui(pads, p => p.buttonSouth, input.GetJoystickUIBinding(InputManager.JoystickUIActions.LeftClick));
        Ui(pads, p => p.buttonNorth, input.GetJoystickUIBinding(InputManager.JoystickUIActions.RightClick));
        Ui(pads, p => p.buttonEast, input.GetJoystickUIBinding(InputManager.JoystickUIActions.Back));
        Act(pads, p => p.startButton, InputManager.Actions.Escape);
    }

    private void Play(ReadOnlyArray<Gamepad> pads, bool select, bool selectAlone)
    {
        Act(pads, p => p.rightTrigger, InputManager.Actions.SwingWeapon);
        Act(pads, p => p.leftTrigger, InputManager.Actions.CastSpell);
        Act(pads, p => p.buttonSouth, InputManager.Actions.ActivateCenterObject);
        Act(pads, p => p.buttonEast, InputManager.Actions.Jump);
        Act(pads, p => p.buttonWest, InputManager.Actions.ReadyWeapon);
        Act(pads, p => p.buttonNorth, InputManager.Actions.Inventory);
        if (select)
        {
            // Select + R1 / L1: quicksave / quickload
            Act(pads, p => p.rightShoulder, InputManager.Actions.QuickSave);
            Act(pads, p => p.leftShoulder, InputManager.Actions.QuickLoad);
        }
        else
        {
            Act(pads, p => p.rightShoulder, InputManager.Actions.RecastSpell);
            Act(pads, p => p.leftShoulder, InputManager.Actions.Crouch);
            Act(pads, p => p.leftStickButton, InputManager.Actions.ToggleRun);
            Act(pads, p => p.rightStickButton, InputManager.Actions.CenterView);
        }
        if (selectAlone)
        {
            TouchscreenInputManager.TriggerAction(InputManager.Actions.CharacterSheet);
        }
        Act(pads, p => p.startButton, InputManager.Actions.Escape);
        Act(pads, p => p.dpad.up, InputManager.Actions.AutoMap);
        Act(pads, p => p.dpad.down, InputManager.Actions.Rest);
        Act(pads, p => p.dpad.left, InputManager.Actions.LogBook);
        Act(pads, p => p.dpad.right, InputManager.Actions.TravelMap);
    }

    private bool selectCombo;

    private void Act(ReadOnlyArray<Gamepad> pads, Func<Gamepad, ButtonControl> button, InputManager.Actions action)
    {
        var key = InputManager.Instance.GetBinding(action);
        if (key == KeyCode.None)
        {
            key = InputManager.Instance.GetBinding(action, false);
        }
        if (key == KeyCode.None)
        {
            return;
        }
        if (Held(pads, button))
        {
            want.Add(key);
        }
    }

    private void Ui(ReadOnlyArray<Gamepad> pads, Func<Gamepad, ButtonControl> button, KeyCode key)
    {
        if (key != KeyCode.None && Held(pads, button))
        {
            want.Add(key);
        }
    }

    // keys go down and up only on change, so the on-screen buttons' own keys are left alone
    private void Apply()
    {
        foreach (var key in held)
        {
            if (!want.Contains(key))
            {
                TouchscreenInputManager.SetKey(key, false);
            }
        }
        foreach (var key in want)
        {
            if (!held.Contains(key))
            {
                TouchscreenInputManager.SetKey(key, true);
            }
        }
        held.Clear();
        held.UnionWith(want);
    }

    private static float Strongest(ReadOnlyArray<Gamepad> pads, Func<Gamepad, Vector2> read)
    {
        var best = 0f;
        foreach (var pad in pads)
        {
            best = Mathf.Max(best, read(pad).magnitude);
        }
        return best;
    }

    private static bool Held(ReadOnlyArray<Gamepad> pads, Func<Gamepad, ButtonControl> button)
    {
        foreach (var pad in pads)
        {
            if (button(pad).isPressed)
            {
                return true;
            }
        }
        return false;
    }

    private static bool Pressed(ReadOnlyArray<Gamepad> pads, Func<Gamepad, ButtonControl> button)
    {
        foreach (var pad in pads)
        {
            if (button(pad).wasPressedThisFrame)
            {
                return true;
            }
        }
        return false;
    }

    private static bool Released(ReadOnlyArray<Gamepad> pads, Func<Gamepad, ButtonControl> button)
    {
        var any = false;
        foreach (var pad in pads)
        {
            if (button(pad).isPressed)
            {
                return false;
            }
            any |= button(pad).wasReleasedThisFrame;
        }
        return any;
    }

    private static bool AnyButtonPressed(ReadOnlyArray<Gamepad> pads)
    {
        foreach (var pad in pads)
        {
            foreach (var control in pad.allControls)
            {
                if (control is ButtonControl b && !b.synthetic && b.wasPressedThisFrame)
                {
                    return true;
                }
            }
        }
        return false;
    }
}
