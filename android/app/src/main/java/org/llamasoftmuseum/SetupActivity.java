package org.llamasoftmuseum;

import android.app.Activity;
import android.content.Intent;
import android.graphics.Color;
import android.os.Bundle;
import android.util.Log;
import android.view.Gravity;
import android.view.View;
import android.view.ViewGroup;
import android.widget.LinearLayout;
import android.widget.ProgressBar;
import android.widget.TextView;
import java.io.BufferedInputStream;
import java.io.File;
import java.io.FileInputStream;
import java.io.FileOutputStream;
import java.io.IOException;
import java.io.InputStream;
import java.io.OutputStream;
import java.nio.charset.StandardCharsets;
import java.util.zip.ZipEntry;
import java.util.zip.ZipInputStream;

/**
 * The app's front door. The first start (and the first after an update) unpacks the files our programs read - the
 * covers, the ROMs, the games that ship - from the .apk (assets/app.zip, tools/android/make_assets.py) into the app's
 * folder, then the launcher starts. The player's saves are elsewhere (App.outside) and never touched.
 */
public class SetupActivity extends Activity {
    private static final String TAG = "llamasoft";

    @Override
    protected void onCreate(Bundle state) {
        super.onCreate(state);
        // (the app's icon with the app already there: Android lays this on top of it - and a second launcher would cover
        // the game being played, then end it. Out of the way: what was on the screen is there again.)
        if (!isTaskRoot() && Intent.ACTION_MAIN.equals(getIntent().getAction())) { finish(); return; }
        final String want = asset("app.version");
        if (!want.isEmpty() && want.equals(read(stamp()))) { go(); return; }

        LinearLayout box = new LinearLayout(this);
        box.setOrientation(LinearLayout.VERTICAL);
        box.setGravity(Gravity.CENTER);
        box.setBackgroundColor(Color.rgb(0xB4, 0x43, 0x10));
        TextView text = new TextView(this);
        text.setText(stamp().exists() ? "Llamasoft Museum\nSetting up the new version" : "Llamasoft Museum\nSetting up - only the first time");
        text.setTextColor(Color.rgb(0xFF, 0xF1, 0xDE));
        text.setTextSize(20);
        text.setGravity(Gravity.CENTER);
        final ProgressBar bar = new ProgressBar(this, null, android.R.attr.progressBarStyleHorizontal);
        bar.setMax(1000);
        int wide = getResources().getDisplayMetrics().widthPixels / 3;
        box.addView(text);
        box.addView(bar, new LinearLayout.LayoutParams(wide, ViewGroup.LayoutParams.WRAP_CONTENT));
        setContentView(box);
        box.setSystemUiVisibility(View.SYSTEM_UI_FLAG_FULLSCREEN | View.SYSTEM_UI_FLAG_HIDE_NAVIGATION | View.SYSTEM_UI_FLAG_IMMERSIVE_STICKY);

        new Thread(() -> {
            String error = null;
            try {
                unpack(bar);
                write(stamp(), want);
            } catch (IOException e) {
                Log.e(TAG, "setting up", e);
                error = String.valueOf(e.getMessage());
            }
            final String failed = error;
            runOnUiThread(() -> {
                if (isFinishing() || isDestroyed()) return;
                if (failed == null) go();
                else text.setText("Could not set up: " + failed + "\nIs there enough free space?");
            });
        }).start();
    }

    private void go() {
        try {
            App.links(this);
        } catch (IOException e) {
            Log.e(TAG, "links", e);
        }
        String[] args = getIntent().getStringArrayExtra("args");
        boolean museum = getIntent().getBooleanExtra("museum", false);   // (tests: straight to the museum)
        Intent i = museum ? new Intent().setClassName(this, "org.llamasoftmuseum.MuseumActivity") : new Intent(this, LauncherActivity.class);
        if (args != null) i.putExtra("args", args);
        startActivity(i);
        finish();
    }

    private File stamp() { return new File(App.base(this), "app.version"); }

    private void unpack(ProgressBar bar) throws IOException {
        final File base = App.base(this);
        final String root = base.getCanonicalPath() + File.separator;
        base.mkdirs();
        stamp().delete();
        long total = 1, done = 0;
        try { total = Math.max(1, Long.parseLong(asset("app.size"))); } catch (NumberFormatException e) { /* no bar */ }
        byte[] buf = new byte[1 << 16];
        try (ZipInputStream zip = new ZipInputStream(new BufferedInputStream(getAssets().open("app.zip"), 1 << 16))) {
            for (ZipEntry e; (e = zip.getNextEntry()) != null; ) {
                File out = new File(base, e.getName());
                if (!out.getCanonicalPath().startsWith(root)) throw new IOException("bad name " + e.getName());
                if (e.isDirectory()) { out.mkdirs(); continue; }
                out.getParentFile().mkdirs();
                try (OutputStream o = new FileOutputStream(out)) {
                    for (int n; (n = zip.read(buf)) > 0; ) {
                        o.write(buf, 0, n);
                        done += n;
                    }
                }
                final int at = (int) (1000 * done / total);
                bar.post(() -> bar.setProgress(at));
            }
        }
    }

    private String asset(String name) {
        try (InputStream in = getAssets().open(name)) { return text(in); } catch (IOException e) { return ""; }
    }
    private static String read(File f) {
        try (InputStream in = new FileInputStream(f)) { return text(in); } catch (IOException e) { return ""; }
    }
    private static String text(InputStream in) throws IOException {
        byte[] b = new byte[256];
        int n = in.read(b);
        return n > 0 ? new String(b, 0, n, StandardCharsets.UTF_8).trim() : "";
    }
    private static void write(File f, String s) throws IOException {
        try (OutputStream o = new FileOutputStream(f)) { o.write(s.getBytes(StandardCharsets.UTF_8)); }
    }
}
