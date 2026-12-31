package org.llamasoftmuseum;

import android.os.Bundle;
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
            List<String> all = Arrays.asList(more);
            int cut = all.indexOf("--");
            godots.addAll(all.subList(0, Math.max(0, cut)));
            ours.addAll(all.subList(cut + 1, all.size()));
        }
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
