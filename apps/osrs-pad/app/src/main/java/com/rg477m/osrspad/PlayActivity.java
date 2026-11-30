package com.rg477m.osrspad;

import android.app.Activity;
import android.content.Intent;
import android.content.pm.PackageManager;
import android.content.pm.ResolveInfo;
import android.os.Bundle;
import android.widget.Toast;

import java.util.Locale;

/**
 * Daijishou's Play button: open Old School RuneScape, or through the PlayBg1, PlayBg2, PlayIwd and
 * PlayPst entries one of Beamdog's games, or the setup if the service is off.
 */
public class PlayActivity extends Activity {
    static final String OSRS = "com.jagex.oldscape.android";
    static final String EXTRA_GAME = "rg477m.game";

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        if (PadAccessibilityService.instance == null) {
            Toast.makeText(this, "Turn on OSRS Pad in Accessibility settings first", Toast.LENGTH_LONG).show();
            startActivity(new Intent(this, MainActivity.class));
            finish();
            return;
        }
        String which = game(getIntent());
        String title = which == null ? "Old School RuneScape" : beamdogTitle(which);
        String pkg = which == null ? OSRS : beamdogPackage(which);
        Intent game = pkg == null ? null : getPackageManager().getLaunchIntentForPackage(pkg);
        if (game != null) {
            game.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK);
            startActivity(game);
        } else {
            Toast.makeText(this, "Install " + title + " from the Play Store first", Toast.LENGTH_LONG).show();
        }
        finish();
    }

    /** The Beamdog game a card asks for: its own entry (PlayBg1, PlayPst...), or the extra; null for OSRS. */
    private static String game(Intent intent) {
        String entry = intent.getComponent() == null ? "" : intent.getComponent().getClassName();
        if (entry.endsWith(".PlayBg1")) return "bg1";
        if (entry.endsWith(".PlayBg2")) return "bg2";
        if (entry.endsWith(".PlayIwd")) return "iwd";
        if (entry.endsWith(".PlayPst")) return "pst";
        return intent.getStringExtra(EXTRA_GAME);
    }

    private static String beamdogTitle(String which) {
        switch (which) {
            case "bg2": return "Baldur's Gate II: Enhanced Edition";
            case "iwd": return "Icewind Dale: Enhanced Edition";
            case "pst": return "Planescape: Torment: Enhanced Edition";
            default: return "Baldur's Gate: Enhanced Edition";
        }
    }

    /** The installed Beamdog app whose name matches, e.g. "Baldur's Gate II" for bg2. */
    private String beamdogPackage(String which) {
        PackageManager pm = getPackageManager();
        Intent launcher = new Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_LAUNCHER);
        for (ResolveInfo app : pm.queryIntentActivities(launcher, 0)) {
            String pkg = app.activityInfo.packageName;
            if (!pkg.startsWith("com.beamdog.")) {
                continue;
            }
            String name = (app.loadLabel(pm) + " " + pkg).toLowerCase(Locale.ROOT);
            boolean second = name.contains(" ii") || name.contains("gate2") || name.contains("gateii")
                    || name.contains("bg2") || name.contains("bgii");
            boolean match;
            switch (which) {
                case "iwd": match = name.contains("icewind"); break;
                case "pst": match = name.contains("planescape") || name.contains("torment"); break;
                case "bg2": match = name.contains("baldur") && second; break;
                default: match = name.contains("baldur") && !second; break;
            }
            if (match) {
                return pkg;
            }
        }
        return null;
    }
}
