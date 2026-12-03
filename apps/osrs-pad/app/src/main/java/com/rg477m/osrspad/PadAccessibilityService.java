package com.rg477m.osrspad;

import android.accessibilityservice.AccessibilityService;
import android.accessibilityservice.GestureDescription;
import android.content.ComponentName;
import android.content.SharedPreferences;
import android.content.pm.PackageManager;
import android.graphics.Bitmap;
import android.graphics.Color;
import android.graphics.Path;
import android.graphics.PixelFormat;
import android.graphics.Shader;
import android.graphics.drawable.BitmapDrawable;
import android.graphics.drawable.GradientDrawable;
import android.os.Handler;
import android.os.Looper;
import android.os.SystemClock;
import android.provider.Settings;
import android.util.DisplayMetrics;
import android.util.Log;
import android.util.TypedValue;
import android.view.Gravity;
import android.view.InputDevice;
import android.view.KeyEvent;
import android.view.MotionEvent;
import android.view.View;
import android.view.WindowManager;
import android.view.accessibility.AccessibilityEvent;
import android.widget.ImageView;
import android.widget.TextView;

import java.util.HashSet;
import java.util.Set;

/**
 * Controller play for Old School RuneScape without root. While OSRS is in front, the controller
 * buttons arrive through the accessibility key filter and become taps, long-presses and pinches
 * at an on-screen cursor. Android gives accessibility services no stick or d-pad axes, so the
 * optional capture window (a focusable 1-pixel overlay) reads those; buttons work without it.
 */
public class PadAccessibilityService extends AccessibilityService {
    private static final String TAG = "OsrsPad";
    static volatile PadAccessibilityService instance;

    private static final long FRAME_MS = 16;
    private static final long TAP_MS = 40;
    private static final long LONG_PRESS_MS = 650;
    private static final float STICK_DEAD = 0.15f;

    private final Handler main = new Handler(Looper.getMainLooper());
    private final Set<String> ignoredPackages = new HashSet<>();
    private WindowManager wm;
    private SharedPreferences prefs;
    private int screenW, screenH;
    private float density;

    private boolean active;
    // Beamdog's Infinity Engine games: the stick is the mouse and the map scrolls, nobody walks
    private boolean infinity;
    private float curX, curY;
    private ImageView cursor;
    private WindowManager.LayoutParams cursorParams;
    private View capture;
    private View crt;
    private TextView card;

    // d-pad keys held (-1/0/1), hat and stick axes from the capture window
    private int keyX, keyY;
    private float hatX, hatY, leftX, leftY, rightX, rightY;
    private long heldSince;
    private boolean moving;
    private long lastCameraSwipe;
    private long lastWalk;

    private final Runnable frame = this::step;

    @Override
    protected void onServiceConnected() {
        instance = this;
        wm = getSystemService(WindowManager.class);
        prefs = getSharedPreferences(MainActivity.PREFS, MODE_PRIVATE);
        DisplayMetrics dm = new DisplayMetrics();
        wm.getDefaultDisplay().getRealMetrics(dm);
        screenW = Math.max(dm.widthPixels, dm.heightPixels);
        screenH = Math.min(dm.widthPixels, dm.heightPixels);
        density = dm.density;
        curX = screenW / 2f;
        curY = screenH / 2f;
        ignoredPackages.add(getPackageName());
        ignoredPackages.add("com.android.systemui");
        String ime = Settings.Secure.getString(getContentResolver(), Settings.Secure.DEFAULT_INPUT_METHOD);
        if (ime != null && ime.contains("/")) {
            ignoredPackages.add(ime.substring(0, ime.indexOf('/')));
        }
    }

    @Override
    public boolean onUnbind(android.content.Intent intent) {
        setActive(false);
        instance = null;
        return super.onUnbind(intent);
    }

    @Override
    public void onInterrupt() {
    }

    @Override
    public void onAccessibilityEvent(AccessibilityEvent event) {
        if (event.getEventType() != AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED || event.getPackageName() == null) {
            return;
        }
        String pkg = event.getPackageName().toString();
        if (ignoredPackages.contains(pkg)) {
            return;
        }
        boolean beamdog = pkg.startsWith("com.beamdog.");
        // a popup, toast or dialog of another app over the game (a sign-in or licence check) is not
        // leaving the game: only another app's own screen is
        if (active && !beamdog && !pkg.equals(PlayActivity.OSRS) && !isActivity(pkg, event.getClassName())) {
            return;
        }
        if (beamdog != infinity && active) {
            setActive(false);
        }
        infinity = beamdog;
        setActive(beamdog || pkg.equals(PlayActivity.OSRS));
    }

    private boolean isActivity(String pkg, CharSequence cls) {
        if (cls == null) {
            return true;
        }
        try {
            getPackageManager().getActivityInfo(new ComponentName(pkg, cls.toString()), 0);
            return true;
        } catch (PackageManager.NameNotFoundException e) {
            return false;
        }
    }

    private void setActive(boolean on) {
        if (on == active) {
            return;
        }
        active = on;
        if (on) {
            if (!infinity && prefs.getBoolean(MainActivity.KEY_CRT, true)) {
                showCrt();
            }
            showCursor();
            setCapture(prefs.getBoolean(MainActivity.KEY_CAPTURE, true));
            showCard(controls(), 9000);
        } else {
            keyX = keyY = 0;
            hatX = hatY = leftX = leftY = rightX = rightY = 0;
            main.removeCallbacks(frame);
            moving = false;
            setCapture(false);
            removeView(cursor);
            cursor = null;
            removeView(crt);
            crt = null;
            removeView(card);
            card = null;
        }
    }

    // ------------------------------------------------------------------ buttons

    @Override
    protected boolean onKeyEvent(KeyEvent event) {
        if (!active || !fromController(event)) {
            return false;
        }
        return handleKey(event);
    }

    private static boolean fromController(KeyEvent event) {
        int source = event.getSource();
        return KeyEvent.isGamepadButton(event.getKeyCode())
                || (source & InputDevice.SOURCE_GAMEPAD) == InputDevice.SOURCE_GAMEPAD
                || (source & InputDevice.SOURCE_JOYSTICK) == InputDevice.SOURCE_JOYSTICK
                || (source & InputDevice.SOURCE_DPAD) == InputDevice.SOURCE_DPAD;
    }

    private boolean handleKey(KeyEvent event) {
        boolean down = event.getAction() == KeyEvent.ACTION_DOWN;
        boolean first = down && event.getRepeatCount() == 0;
        switch (event.getKeyCode()) {
            case KeyEvent.KEYCODE_DPAD_LEFT:
                keyX = down ? -1 : (keyX == -1 ? 0 : keyX);
                break;
            case KeyEvent.KEYCODE_DPAD_RIGHT:
                keyX = down ? 1 : (keyX == 1 ? 0 : keyX);
                break;
            case KeyEvent.KEYCODE_DPAD_UP:
                keyY = down ? -1 : (keyY == -1 ? 0 : keyY);
                break;
            case KeyEvent.KEYCODE_DPAD_DOWN:
                keyY = down ? 1 : (keyY == 1 ? 0 : keyY);
                break;
            case KeyEvent.KEYCODE_BUTTON_A:
            case KeyEvent.KEYCODE_BUTTON_THUMBR:
            case KeyEvent.KEYCODE_DPAD_CENTER:
                if (first) {
                    press(TAP_MS);
                }
                return true;
            case KeyEvent.KEYCODE_BUTTON_B:
                // B backs out in the Infinity games, as on their console versions
                if (first) {
                    if (infinity) {
                        performGlobalAction(GLOBAL_ACTION_BACK);
                    } else {
                        press(LONG_PRESS_MS);
                    }
                }
                return true;
            case KeyEvent.KEYCODE_BUTTON_THUMBL:
                if (first) {
                    press(LONG_PRESS_MS);
                }
                return true;
            case KeyEvent.KEYCODE_BUTTON_L1:
                if (first) {
                    pinch(false);
                }
                return true;
            case KeyEvent.KEYCODE_BUTTON_R1:
                if (first) {
                    pinch(true);
                }
                return true;
            case KeyEvent.KEYCODE_BUTTON_X:
                if (first) {
                    curX = screenW / 2f;
                    curY = screenH / 2f;
                    placeCursor();
                }
                return true;
            case KeyEvent.KEYCODE_BUTTON_Y:
                if (first) {
                    if (infinity) {
                        press(LONG_PRESS_MS);
                    } else {
                        performGlobalAction(GLOBAL_ACTION_BACK);
                    }
                }
                return true;
            case KeyEvent.KEYCODE_BUTTON_SELECT:
                if (first) {
                    if (capture != null) {
                        // the capture window holds focus; without it OSRS gets the tap and opens its keyboard
                        setCapture(false);
                        press(TAP_MS);
                        showCard("Chat: type on the keyboard. Select again for the sticks and d-pad.", 2500);
                    } else {
                        setCapture(true);
                        showCard("Sticks and d-pad back on", 1500);
                    }
                }
                return true;
            case KeyEvent.KEYCODE_BUTTON_START:
                if (first) {
                    showCard(controls(), 15000);
                }
                return true;
            default:
                return false;
        }
        if (down) {
            startMoving();
        }
        return true;
    }

    // ------------------------------------------------------------------ cursor movement

    private void startMoving() {
        if (!moving) {
            moving = true;
            heldSince = SystemClock.uptimeMillis();
            main.post(frame);
        }
    }

    private void step() {
        // OSRS: left stick walks, right stick is the cursor, d-pad turns the camera.
        // Infinity games: left stick is the cursor, right stick or d-pad scrolls the map.
        float camX = keyX != 0 ? keyX : (hatX != 0 || !infinity ? hatX : rightX);
        float camY = keyY != 0 ? keyY : (hatY != 0 || !infinity ? hatY : rightY);
        float dx = infinity ? leftX : rightX;
        float dy = infinity ? leftY : rightY;
        boolean cursorMoves = dx != 0 || dy != 0;
        boolean cameraMoves = camX != 0 || camY != 0;
        boolean walks = !infinity && Math.hypot(leftX, leftY) > 0.5;
        if (!active || (!cursorMoves && !cameraMoves && !walks)) {
            moving = false;
            return;
        }
        long now = SystemClock.uptimeMillis();
        // one tap a couple of tiles from the character per game tick (0.6 s)
        if (walks && now - lastWalk > 600) {
            lastWalk = now;
            walk(leftX, leftY);
        }
        if (cameraMoves && now - lastCameraSwipe > 180) {
            lastCameraSwipe = now;
            swipeCamera(camX, camY);
        }
        if (cursorMoves) {
            float base = prefs.getInt(MainActivity.KEY_SPEED, 2) * 0.3f + 0.3f;
            // speeds up over the first second of holding, for both fine aim and crossing the screen
            float ramp = Math.min(1f, (now - heldSince) / 1000f);
            float speed = screenH * base * (0.35f + 0.65f * ramp) * FRAME_MS / 1000f;
            curX = clamp(curX + dx * speed, 0, screenW - 1);
            curY = clamp(curY + dy * speed, 0, screenH - 1);
            placeCursor();
        }
        main.postDelayed(frame, FRAME_MS);
    }

    private String controls() {
        return infinity ? MainActivity.infinityControls() : MainActivity.controls();
    }

    private static float clamp(float v, float lo, float hi) {
        return Math.max(lo, Math.min(hi, v));
    }

    private void onAxes(MotionEvent e) {
        hatX = Math.round(e.getAxisValue(MotionEvent.AXIS_HAT_X));
        hatY = Math.round(e.getAxisValue(MotionEvent.AXIS_HAT_Y));
        float lx = e.getAxisValue(MotionEvent.AXIS_X);
        float ly = e.getAxisValue(MotionEvent.AXIS_Y);
        if (Math.hypot(lx, ly) < STICK_DEAD) {
            lx = ly = 0;
        }
        // the right stick is on Z/RZ on most pads, RX/RY on some
        float rx = e.getAxisValue(MotionEvent.AXIS_Z);
        float ry = e.getAxisValue(MotionEvent.AXIS_RZ);
        if (Math.hypot(rx, ry) < STICK_DEAD) {
            rx = e.getAxisValue(MotionEvent.AXIS_RX);
            ry = e.getAxisValue(MotionEvent.AXIS_RY);
        }
        if (Math.hypot(rx, ry) < STICK_DEAD) {
            rx = ry = 0;
        }
        boolean wasStill = rightX == 0 && rightY == 0;
        leftX = lx;
        leftY = ly;
        rightX = rx;
        rightY = ry;
        if (wasStill) {
            heldSince = SystemClock.uptimeMillis();
        }
        if (hatX != 0 || hatY != 0 || leftX != 0 || leftY != 0 || rightX != 0 || rightY != 0) {
            startMoving();
        }
    }

    // ------------------------------------------------------------------ gestures

    private void press(long ms) {
        Path p = new Path();
        p.moveTo(curX, curY);
        dispatch(new GestureDescription.StrokeDescription(p, 0, ms));
    }

    /** Taps the ground about two tiles from the character, who stands in the middle of the screen. */
    private void walk(float x, float y) {
        double angle = Math.atan2(y, x);
        // eight directions, like walking with the arrow keys
        angle = Math.round(angle / (Math.PI / 4)) * (Math.PI / 4);
        float dist = screenH * 0.14f;
        Path p = new Path();
        p.moveTo(screenW / 2f + (float) Math.cos(angle) * dist, screenH / 2f + (float) Math.sin(angle) * dist);
        dispatch(new GestureDescription.StrokeDescription(p, 0, TAP_MS));
    }

    private void pinch(boolean in) {
        float cx = screenW / 2f, cy = screenH / 2f;
        float near = screenH * 0.06f, far = screenH * 0.22f;
        float from = in ? near : far, to = in ? far : near;
        Path a = new Path();
        a.moveTo(cx - from, cy);
        a.lineTo(cx - to, cy);
        Path b = new Path();
        b.moveTo(cx + from, cy);
        b.lineTo(cx + to, cy);
        dispatch(new GestureDescription.StrokeDescription(a, 0, 200),
                new GestureDescription.StrokeDescription(b, 0, 200));
    }

    private void swipeCamera(float dx, float dy) {
        float cx = screenW / 2f, cy = screenH * 0.45f;
        float len = screenH * 0.18f;
        Path p = new Path();
        p.moveTo(cx, cy);
        p.lineTo(cx - dx * len, cy - dy * len * 0.6f);
        dispatch(new GestureDescription.StrokeDescription(p, 0, 150));
    }

    private void dispatch(GestureDescription.StrokeDescription... strokes) {
        GestureDescription.Builder g = new GestureDescription.Builder();
        for (GestureDescription.StrokeDescription s : strokes) {
            g.addStroke(s);
        }
        if (!dispatchGesture(g.build(), null, null)) {
            Log.w(TAG, "gesture refused");
        }
    }

    // ------------------------------------------------------------------ overlays

    private WindowManager.LayoutParams overlay(int flags) {
        WindowManager.LayoutParams p = new WindowManager.LayoutParams(
                WindowManager.LayoutParams.WRAP_CONTENT, WindowManager.LayoutParams.WRAP_CONTENT,
                WindowManager.LayoutParams.TYPE_ACCESSIBILITY_OVERLAY,
                flags | WindowManager.LayoutParams.FLAG_NOT_TOUCHABLE
                        | WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN
                        | WindowManager.LayoutParams.FLAG_LAYOUT_NO_LIMITS,
                PixelFormat.TRANSLUCENT);
        p.gravity = Gravity.TOP | Gravity.START;
        p.layoutInDisplayCutoutMode = WindowManager.LayoutParams.LAYOUT_IN_DISPLAY_CUTOUT_MODE_ALWAYS;
        return p;
    }

    /**
     * A CRT look over OSRS: a dark scanline every third row and a faint
     * aperture grille, one tiled 3x3 pattern, passing every touch through.
     */
    private void showCrt() {
        if (crt != null) {
            return;
        }
        int[] px = new int[9];
        int[] grille = {0x0CFF0000, 0x0C00FF00, 0x0C0000FF};
        for (int y = 0; y < 3; y++) {
            for (int x = 0; x < 3; x++) {
                px[y * 3 + x] = y == 2 ? 0x5A000000 : grille[x];
            }
        }
        BitmapDrawable tile = new BitmapDrawable(getResources(), Bitmap.createBitmap(px, 3, 3, Bitmap.Config.ARGB_8888));
        tile.setTileModeXY(Shader.TileMode.REPEAT, Shader.TileMode.REPEAT);
        tile.setFilterBitmap(false);
        crt = new View(this);
        crt.setBackground(tile);
        WindowManager.LayoutParams p = overlay(WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE);
        p.width = WindowManager.LayoutParams.MATCH_PARENT;
        p.height = WindowManager.LayoutParams.MATCH_PARENT;
        if (!addView(crt, p)) {
            crt = null;
        }
    }

    private void showCursor() {
        if (cursor != null) {
            return;
        }
        cursor = new ImageView(this);
        cursor.setImageResource(R.drawable.cursor);
        cursorParams = overlay(WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE);
        placeCursorParams();
        if (!addView(cursor, cursorParams)) {
            cursor = null;
        }
        tintCursor();
    }

    private void placeCursorParams() {
        // the arrow's tip is 2/24 of the 34dp drawable in from its corner
        int tip = Math.round(34 * density * 2 / 24f);
        cursorParams.x = Math.round(curX) - tip;
        cursorParams.y = Math.round(curY) - tip;
    }

    private void placeCursor() {
        if (cursor == null) {
            return;
        }
        placeCursorParams();
        wm.updateViewLayout(cursor, cursorParams);
    }

    private void tintCursor() {
        if (cursor == null) {
            return;
        }
        cursor.clearColorFilter();
    }

    /** The 1-pixel focusable window that receives the d-pad hat and sticks. */
    private void setCapture(boolean on) {
        if (on && capture == null) {
            capture = new View(this) {
                @Override
                public boolean onGenericMotionEvent(MotionEvent e) {
                    int src = e.getSource();
                    if (((src & InputDevice.SOURCE_JOYSTICK) == InputDevice.SOURCE_JOYSTICK
                            || (src & InputDevice.SOURCE_GAMEPAD) == InputDevice.SOURCE_GAMEPAD
                            || (src & InputDevice.SOURCE_DPAD) == InputDevice.SOURCE_DPAD)
                            && e.getAction() == MotionEvent.ACTION_MOVE) {
                        onAxes(e);
                        return true;
                    }
                    return super.onGenericMotionEvent(e);
                }

                @Override
                public boolean dispatchKeyEvent(KeyEvent e) {
                    // buttons normally arrive through the key filter; this catches any it missed
                    return (active && fromController(e) && handleKey(e)) || super.dispatchKeyEvent(e);
                }
            };
            capture.setFocusable(true);
            capture.setFocusableInTouchMode(true);
            WindowManager.LayoutParams p = overlay(0);
            p.width = 1;
            p.height = 1;
            if (addView(capture, p)) {
                capture.requestFocus();
            } else {
                capture = null;
            }
        } else if (!on && capture != null) {
            removeView(capture);
            capture = null;
            hatX = hatY = leftX = leftY = rightX = rightY = 0;
        }
    }

    private void showCard(String text, long ms) {
        if (card == null) {
            card = new TextView(this);
            card.setTextColor(Color.WHITE);
            card.setTextSize(TypedValue.COMPLEX_UNIT_SP, 15);
            int pad = Math.round(16 * density);
            card.setPadding(pad, pad, pad, pad);
            GradientDrawable bg = new GradientDrawable();
            bg.setColor(0xE0101418);
            bg.setCornerRadius(pad);
            card.setBackground(bg);
            WindowManager.LayoutParams p = overlay(WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE);
            p.gravity = Gravity.CENTER;
            if (!addView(card, p)) {
                card = null;
                return;
            }
        }
        card.setText(text);
        main.removeCallbacksAndMessages(card);
        TextView shown = card;
        main.postAtTime(() -> {
            if (card == shown) {
                removeView(card);
                card = null;
            }
        }, shown, SystemClock.uptimeMillis() + ms);
    }

    private boolean addView(View v, WindowManager.LayoutParams p) {
        try {
            wm.addView(v, p);
            return true;
        } catch (RuntimeException e) {
            Log.e(TAG, "overlay", e);
            return false;
        }
    }

    private void removeView(View v) {
        if (v != null) {
            try {
                wm.removeView(v);
            } catch (RuntimeException ignored) {
                // already gone
            }
        }
    }
}
