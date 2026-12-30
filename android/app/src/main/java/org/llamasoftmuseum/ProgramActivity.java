package org.llamasoftmuseum;

import android.content.pm.ActivityInfo;
import android.os.Bundle;
import android.os.Process;
import org.libsdl.app.SDLActivity;

/**
 * One of our programs (lib<program>.so, SDL linked into it) as an SDL activity, in a process of its own (the manifest):
 * on a PC the launcher starts retro8.exe; here it starts this. The process ends with it - our programs are written to
 * run once.
 */
public class ProgramActivity extends SDLActivity {
    protected String program() {
        String p = getIntent().getStringExtra("program");
        return p != null && p.matches("[A-Za-z0-9_]+") ? p : "retro8";
    }

    @Override
    protected void onCreate(Bundle state) {
        App.environment(this, program(), false);
        super.onCreate(state);
        plain();
        if (!mBrokenLibraries) App.environment(this, program(), true);   // (our program starts later: at onResume)
    }

    /** Android lightens whatever holds the focus once a pad or a keyboard is used: here that is the whole picture. */
    static void plain() {
        if (mSurface != null) mSurface.setDefaultFocusHighlightEnabled(false);
    }

    @Override
    protected String[] getLibraries() { return new String[] { program() }; }

    @Override
    protected String[] getArguments() {
        String[] a = getIntent().getStringArrayExtra("args");
        return a != null ? a : new String[0];
    }

    /** Landscape either way up, whatever the window's shape - but the Pocket PC's games are a tall picture: any way it is held. */
    @Override
    public void setOrientationBis(int w, int h, boolean resizable, String hint) {
        setRequestedOrientation(program().equals("pocketpc") ? ActivityInfo.SCREEN_ORIENTATION_FULL_USER
            : ActivityInfo.SCREEN_ORIENTATION_SENSOR_LANDSCAPE);
    }

    @Override
    protected void onDestroy() {
        super.onDestroy();
        if (isFinishing()) Process.killProcess(Process.myPid());
    }
}
