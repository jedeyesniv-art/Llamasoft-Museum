package org.llamasoftmuseum;

import android.app.Activity;
import android.content.Context;
import android.system.Os;
import java.io.File;
import java.io.IOException;
import org.libsdl.app.SDLActivity;

/** Where the app's folders are, and the environment our native programs read (src/android/shim.h). */
final class App {
    private App() {}

    /** The programs' folder: what Collection\ is in a PC play folder (art, roms, the library ...). */
    static File base(Context c) { return new File(c.getFilesDir(), "app"); }

    /** The player's own: Game Files and userdata (saves, settings, logs) - reachable over USB, kept by an update. */
    static File outside(Context c) {
        File f = c.getExternalFilesDir(null);
        return f != null ? f : new File(c.getFilesDir(), "outside");
    }

    /**
     * Twice: before our library is loaded, and again (inNative) through SDL once it is - under an emulator's ARM
     * translation the native side has an environment of its own, which Os.setenv does not reach.
     */
    static void environment(Activity a, String program, boolean inNative) {
        String[][] all = {
            { "LM_BASE", base(a).getPath() },
            { "LM_OUTSIDE", outside(a).getPath() },
            { "LM_LIBS", a.getApplicationInfo().nativeLibraryDir },
            { "LM_PROGRAM", program },
            { "SDL_ANDROID_TRAP_BACK_BUTTON", "1" },
            { "TMPDIR", a.getCacheDir().getPath() },
            { "HOME", a.getFilesDir().getPath() },
        };
        for (String[] e : all) {
            try {
                if (inNative) SDLActivity.nativeSetenv(e[0], e[1]);
                else Os.setenv(e[0], e[1], true);
            } catch (Exception x) {
                android.util.Log.e("llamasoft", "environment", x);
            }
        }
    }

    /** app/userdata, "app/Game Files" and the like are links to the player's folder outside. */
    static void links(Context c) throws IOException {
        // (the folded-in collections' programs have a userdata of their own, and look for game files in "game" beside them)
        String[][] all = {
            { "userdata", "userdata" }, { "Game Files", "Game Files" },
            { "lightsynth/userdata", "lightsynth/userdata" }, { "lightsynth/game", "Game Files" },
            { "lightsynth/Trip-A-Tron/userdata", "lightsynth/Trip-A-Tron/userdata" },
            { "lightsynth/Neon/userdata", "lightsynth/Neon/userdata" },
            { "tempest/userdata", "tempest/userdata" }, { "tempest/game", "Game Files" },
        };
        new File(outside(c), "Music").mkdirs();   // (the player's own, for the light synths: music_source.h)
        for (String[] pair : all) {
            File there = new File(outside(c), pair[1]), link = new File(base(c), pair[0]);
            there.mkdirs();
            link.getParentFile().mkdirs();
            if (link.exists()) continue;
            try {
                Os.symlink(there.getPath(), link.getPath());
            } catch (Exception e) {
                throw new IOException(e);
            }
        }
    }
}
