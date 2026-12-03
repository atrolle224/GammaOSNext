package com.rg477m.osrspad;

import android.app.Activity;
import android.content.Intent;
import android.content.SharedPreferences;
import android.net.Uri;
import android.os.Bundle;
import android.provider.Settings;
import android.util.TypedValue;
import android.view.InputDevice;
import android.view.KeyEvent;
import android.widget.Button;
import android.widget.CheckBox;
import android.widget.LinearLayout;
import android.widget.ScrollView;
import android.widget.SeekBar;
import android.widget.TextView;

/** Turning the service on, the options, and the controls. */
public class MainActivity extends Activity {
    static final String PREFS = "pad";
    static final String KEY_CAPTURE = "capture";
    static final String KEY_SPEED = "speed";
    static final String KEY_CRT = "crt";

    private TextView status;
    private TextView tester;

    static String infinityControls() {
        return "BALDUR'S GATE / ICEWIND DALE / PLANESCAPE CONTROLS\n\n"
                + "Left stick  -  move the cursor, faster the longer you hold\n"
                + "Right stick or d-pad  -  scroll the map\n"
                + "A or R3 (right stick click)  -  tap: select, move, attack, talk\n"
                + "B  -  back\n"
                + "Y or L3 (left stick click)  -  long-press at the cursor\n"
                + "L1 / R1  -  zoom out / in\n"
                + "X  -  cursor back to the middle of the screen\n"
                + "Select  -  keyboard: point the cursor at a text box first; Select again when done\n"
                + "Start  -  show these controls\n\n"
                + "Touch still works as normal.";
    }

    static String controls() {
        return "OSRS PAD CONTROLS\n\n"
                + "Left stick  -  walk a couple of steps that way\n"
                + "Right stick  -  move the cursor, faster the longer you hold\n"
                + "D-pad  -  turn the camera\n"
                + "A or R3 (right stick click)  -  tap / attack / interact at the cursor\n"
                + "B or L3 (left stick click)  -  long-press: the right-click options menu\n"
                + "L1 / R1  -  zoom out / in\n"
                + "X  -  cursor back to the middle of the screen\n"
                + "Y  -  back: close the open interface\n"
                + "Select  -  chat: point the cursor at the chat box first; Select again when done\n"
                + "Start  -  show these controls\n\n"
                + "Touch still works as normal.";
    }

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        SharedPreferences prefs = getSharedPreferences(PREFS, MODE_PRIVATE);
        int pad = Math.round(20 * getResources().getDisplayMetrics().density);

        LinearLayout box = new LinearLayout(this);
        box.setOrientation(LinearLayout.VERTICAL);
        box.setPadding(pad, pad, pad, pad);

        TextView title = new TextView(this);
        title.setText("OSRS Pad");
        title.setTextSize(TypedValue.COMPLEX_UNIT_SP, 26);
        box.addView(title);

        TextView about = new TextView(this);
        about.setText("Plays the official Old School RuneScape app, and Beamdog's Baldur's Gate, Baldur's Gate II, "
                + "Icewind Dale and Planescape: Torment (Enhanced Editions), with your controller, no root needed. "
                + "It only acts while one of those games is open.\n\n"
                + "One-time setup:\n"
                + "1. Tap \"Accessibility settings\" and turn on OSRS Pad.\n"
                + "2. If Android says it's a restricted setting: tap \"App info\" below, then the ⋮ menu "
                + "(top right) → \"Allow restricted settings\", and do step 1 again.");
        about.setTextSize(TypedValue.COMPLEX_UNIT_SP, 15);
        about.setPadding(0, pad / 2, 0, pad / 2);
        box.addView(about);

        status = new TextView(this);
        status.setTextSize(TypedValue.COMPLEX_UNIT_SP, 16);
        box.addView(status);

        Button access = new Button(this);
        access.setText("Accessibility settings");
        access.setOnClickListener(v -> startActivity(new Intent(Settings.ACTION_ACCESSIBILITY_SETTINGS)));
        box.addView(access);

        Button info = new Button(this);
        info.setText("App info");
        info.setOnClickListener(v -> startActivity(new Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                Uri.parse("package:" + getPackageName()))));
        box.addView(info);

        Button play = new Button(this);
        play.setText("Play Old School RuneScape");
        play.setOnClickListener(v -> startActivity(new Intent(this, PlayActivity.class)));
        box.addView(play);

        CheckBox capture = new CheckBox(this);
        capture.setText("Read the d-pad and sticks (needed on controllers whose d-pad works like a stick, "
                + "such as Xbox ones; turn off if OSRS misbehaves)");
        capture.setChecked(prefs.getBoolean(KEY_CAPTURE, true));
        capture.setOnCheckedChangeListener((b, on) -> prefs.edit().putBoolean(KEY_CAPTURE, on).apply());
        box.addView(capture);

        CheckBox crt = new CheckBox(this);
        crt.setText("CRT look: scanlines over the game (from the next time OSRS opens)");
        crt.setChecked(prefs.getBoolean(KEY_CRT, true));
        crt.setOnCheckedChangeListener((b, on) -> prefs.edit().putBoolean(KEY_CRT, on).apply());
        box.addView(crt);

        TextView speedLabel = new TextView(this);
        speedLabel.setText("Cursor speed");
        speedLabel.setPadding(0, pad / 2, 0, 0);
        box.addView(speedLabel);
        SeekBar speed = new SeekBar(this);
        speed.setMax(6);
        speed.setProgress(prefs.getInt(KEY_SPEED, 2));
        speed.setOnSeekBarChangeListener(new SeekBar.OnSeekBarChangeListener() {
            @Override
            public void onProgressChanged(SeekBar s, int value, boolean fromUser) {
                prefs.edit().putInt(KEY_SPEED, value).apply();
            }

            @Override
            public void onStartTrackingTouch(SeekBar s) {
            }

            @Override
            public void onStopTrackingTouch(SeekBar s) {
            }
        });
        box.addView(speed);

        tester = new TextView(this);
        tester.setText("Controller test: press a button on the controller to see its name and code here.");
        tester.setTextSize(TypedValue.COMPLEX_UNIT_SP, 15);
        tester.setPadding(0, pad, 0, 0);
        box.addView(tester);

        TextView controls = new TextView(this);
        controls.setText(controls() + "\n\n" + infinityControls());
        controls.setTextSize(TypedValue.COMPLEX_UNIT_SP, 15);
        controls.setPadding(0, pad, 0, 0);
        box.addView(controls);

        ScrollView scroll = new ScrollView(this);
        scroll.addView(box);
        setContentView(scroll);
    }

    @Override
    public boolean dispatchKeyEvent(KeyEvent e) {
        if (e.getDevice() != null && (KeyEvent.isGamepadButton(e.getKeyCode())
                || (e.getSource() & InputDevice.SOURCE_DPAD) == InputDevice.SOURCE_DPAD)) {
            if (e.getAction() == KeyEvent.ACTION_DOWN) {
                tester.setText("Controller test\n" + e.getDevice().getName() + "  (vendor "
                        + String.format("%04x", e.getDevice().getVendorId()) + ", product "
                        + String.format("%04x", e.getDevice().getProductId()) + ")\nButton: "
                        + KeyEvent.keyCodeToString(e.getKeyCode()) + " (" + e.getKeyCode() + ")");
            }
        }
        return super.dispatchKeyEvent(e);
    }

    @Override
    protected void onResume() {
        super.onResume();
        status.setText(PadAccessibilityService.instance != null
                ? "Ready: open Old School RuneScape."
                : "Off: turn it on in Accessibility settings.");
    }
}
