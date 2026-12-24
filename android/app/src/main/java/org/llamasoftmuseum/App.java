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

    /** app/userdata and "app/Game Files" are links to the player's folder outside. */
    static void links(Context c) throws IOException {
        for (String name : new String[] { "userdata", "Game Files" }) {
            File there = new File(outside(c), name), link = new File(base(c), name);
            there.mkdirs();
            if (link.exists()) continue;
            try {
                Os.symlink(there.getPath(), link.getPath());
            } catch (Exception e) {
                throw new IOException(e);
            }
        }
    }
}
