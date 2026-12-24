package org.llamasoftmuseum;

import android.content.pm.ActivityInfo;
import android.view.KeyEvent;
import org.libsdl.app.SDLActivity;

/**
 * Frogacuda's Gridrunner++ Enhanced Edition (third_party/grpp), which brings touch controls, menus and screen
 * directions of its own: this does what its own activity does. Its SDL is a libSDL3.so (ours are linked with theirs inside).
 */
public final class PortActivity extends ProgramActivity {
    private static final int GRPP_ORIENTATION = 0x8052;   // (GridrunnerActivity.java's)
    private volatile int grppOrientation = 3;

    static boolean runs(String program) { return program.equals("grpp_enhanced"); }

    @Override
    protected String[] getLibraries() { return new String[] { "SDL3", program() }; }

    @Override
    public void setOrientationBis(int w, int h, boolean resizable, String hint) {
        runOnUiThread(this::applyGrpp);
    }

    private void applyGrpp() {
        int[] all = { ActivityInfo.SCREEN_ORIENTATION_PORTRAIT, ActivityInfo.SCREEN_ORIENTATION_LANDSCAPE,
                      ActivityInfo.SCREEN_ORIENTATION_REVERSE_LANDSCAPE, ActivityInfo.SCREEN_ORIENTATION_FULL_USER };
        setRequestedOrientation(all[grppOrientation]);
    }

    @Override
    protected boolean onUnhandledMessage(int command, Object param) {
        if (command == GRPP_ORIENTATION && param instanceof Integer) {
            int mode = (Integer) param;
            if (mode >= 0 && mode <= 3) { grppOrientation = mode; applyGrpp(); }
            return true;
        }
        return super.onUnhandledMessage(command, param);
    }

    @Override
    public void onBackPressed() {
        SDLActivity.onNativeKeyDown(KeyEvent.KEYCODE_BACK);
        SDLActivity.onNativeKeyUp(KeyEvent.KEYCODE_BACK);
    }
}
