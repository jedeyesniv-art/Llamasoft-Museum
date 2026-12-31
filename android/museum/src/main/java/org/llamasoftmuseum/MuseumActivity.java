package org.llamasoftmuseum;


import android.os.Process;
import java.io.File;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.List;
import org.godotengine.godot.GodotActivity;

/**
 * The museum (src/museum, a Godot project) on Android. Its scripts are in the .apk's assets
 * (tools/museum/export_android.sh); its own files (textures, models, films) are
 * in museum/files: beside the player's files (Android/data/<app>/files/museum), else in the app's own.
 * src/museum/paths.gd is told where it all is.
 */
public class MuseumActivity extends GodotActivity {
    private static native void keepNothing();
    private static native void handBack();
    private static boolean native_ = false;
    static {
        try { System.loadLibrary("museum_mem"); native_ = true; keepNothing(); } catch (UnsatisfiedLinkError e) { /* as it was */ }
    }

    /** Its memory handed back twice a second while it is built and first drawn, then every ten. */
    @Override
    protected void onCreate(android.os.Bundle state) {
        super.onCreate(state);
        new Thread(() -> {   // (touchHLE's own files, for the iPad: read out of the app by its activity, but an exhibit has none)
            File to = new File(base(), "touchhle");
            for (String s : new String[] { "touchHLE_dylibs", "touchHLE_fonts", "touchHLE_default_options.txt" }) unpack(s, to);
        }).start();
        // (the screen steady at 60: left to itself it went 48, 60, 80 as the museum's rate moved, and the games' ticks with it)
        android.view.WindowManager.LayoutParams p = getWindow().getAttributes();
        p.preferredRefreshRate = 60f;
        // (the whole screen, under the camera too: a black strip at its side otherwise. The buttons keep clear of it)
        if (android.os.Build.VERSION.SDK_INT >= 28)
            p.layoutInDisplayCutoutMode = android.os.Build.VERSION.SDK_INT >= 30 ? 3 : 1;   // (ALWAYS : SHORT_EDGES)
        getWindow().setAttributes(p);
        if (!native_) return;
        Thread t = new Thread(() -> {
            for (int i = 0; ; ++i) {
                try { Thread.sleep(i < 180 ? 500 : 10000); } catch (InterruptedException e) { return; }
                handBack();
            }
        });
        t.setDaemon(true);
        t.start();
    }

    // (the phone's own bars away, and again after each time something else was in front)
    @Override
    public void onWindowFocusChanged(boolean here) {
        super.onWindowFocusChanged(here);
        if (!here) return;
        if (android.os.Build.VERSION.SDK_INT >= 30) {
            // (nothing kept back at the edges: the camera's side too)
            getWindow().setDecorFitsSystemWindows(false);
            android.view.WindowInsetsController c = getWindow().getInsetsController();
            if (c == null) return;
            c.setSystemBarsBehavior(android.view.WindowInsetsController.BEHAVIOR_SHOW_TRANSIENT_BARS_BY_SWIPE);
            c.hide(android.view.WindowInsets.Type.systemBars());
        } else getWindow().getDecorView().setSystemUiVisibility(0x1706);   // (sticky immersive, full screen, laid out under the bars)
    }

    private void unpack(String name, File to) {
        try {
            String[] inside = getAssets().list(name);
            if (inside != null && inside.length > 0) {
                for (String s : inside) unpack(name + "/" + s, to);
                return;
            }
            File out = new File(to, name), part = new File(to, name + ".part");
            out.getParentFile().mkdirs();
            try (java.io.InputStream in = getAssets().open(name)) {
                if (out.length() > 0 && out.length() == in.available()) return;
                try (java.io.FileOutputStream f = new java.io.FileOutputStream(part)) {
                    byte[] b = new byte[65536];
                    for (int n; (n = in.read(b)) > 0; ) f.write(b, 0, n);
                }
            }
            part.renameTo(out);
        } catch (java.io.IOException e) { android.util.Log.w("museum", "touchHLE's " + name + ": " + e); }
    }

    private File base() { return new File(getFilesDir(), "app"); }

    private File museum() {
        File outside = getExternalFilesDir(null);
        File there = outside != null ? new File(outside, "museum") : null;
        return there != null && new File(there, "files").isDirectory() ? there : new File(base(), "museum");
    }

    @Override
    public List<String> getCommandLine() {
        List<String> a = new ArrayList<>(super.getCommandLine());
        String[] more = getIntent().getStringArrayExtra("args");
        List<String> ours = new ArrayList<>(), godots = new ArrayList<>();
        // (tests: what stands before a "--" is Godot's own)
        if (more != null) {
            // (am's --esa: a comma inside one comes as "\,")
            for (int i = 0; i < more.length; ++i) more[i] = more[i].replace("\\,", ",");
            List<String> all = Arrays.asList(more);
            int cut = all.indexOf("--");
            godots.addAll(all.subList(0, Math.max(0, cut)));
            ours.addAll(all.subList(cut + 1, all.size()));
        }
        a.add("--edge_to_edge");   // (the whole screen, under the camera too: a black strip at its side otherwise)
        a.add("--fullscreen");
        a.addAll(godots);
        a.add("--");
        a.add("--collection=" + base().getPath());
        a.add("--museum=" + museum().getPath());
        File outside = getExternalFilesDir(null);
        a.add("--outside=" + (outside != null ? outside : new File(getFilesDir(), "outside")).getPath());
        a.add("--libs=" + getApplicationInfo().nativeLibraryDir);
        // (Godot may not look into that folder: told what is in it)
        StringBuilder all = new StringBuilder();
        String[] there = new File(getApplicationInfo().nativeLibraryDir).list();
        if (there != null) for (String f : there) if (f.startsWith("lib") && f.endsWith(".so")) all.append(f, 3, f.length() - 3).append(',');
        a.add("--programs=" + all);
        a.addAll(ours);
        return a;
    }

    @Override
    protected void onDestroy() {
        super.onDestroy();
        if (isFinishing()) Process.killProcess(Process.myPid());
    }
}
