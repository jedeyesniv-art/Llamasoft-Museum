package org.llamasoftmuseum;

import android.content.pm.ActivityInfo;
import android.os.Bundle;
import android.os.Process;
import android.os.SystemClock;
import android.system.Os;
import android.view.InputDevice;
import android.view.KeyEvent;
import android.widget.Toast;
import org.libsdl2.app.SDLActivity;

/**
 * The iOS games on our touchHLE (tools/android/build_touchhle.sh). It is an SDL 2 program: its Java half is SDL 2's own
 * under another name (org.libsdl2.app), beside our SDL 3. The games are touch games, so there is no touch pad of ours over
 * them. Which way up: orientation(). Back is the game's own (pause, exit); twice quickly, back to the launcher.
 */
public final class TouchHLEActivity extends SDLActivity {
    private long lastBack;

    static boolean runs(String program) { return program.equals("touchhle"); }

    @Override
    protected void onCreate(Bundle state) {
        try {
            Os.setenv("TMPDIR", getCacheDir().getPath(), true);
        } catch (Exception e) {
            android.util.Log.e("llamasoft", "environment", e);
        }
        super.onCreate(state);
        if (mSurface != null) mSurface.setDefaultFocusHighlightEnabled(false);   // (ProgramActivity.plain)
        setRequestedOrientation(orientation());
    }

    @Override
    protected String[] getLibraries() { return new String[] { "SDL2", "touchhle" }; }

    @Override
    protected String[] getArguments() {
        String[] a = getIntent().getStringArrayExtra("args");
        if (a == null) return new String[0];
        for (int i = 0; i < a.length; i++) a[i] = a[i].replace("\\,", ",");   // (check_games.py's: `am` keeps the \ of a comma in a list)
        return a;
    }

    @Override
    public void setOrientationBis(int w, int h, boolean resizable, String hint) {
        setRequestedOrientation(orientation());
    }

    /** The wide games are wide; the upright ones turn with the phone, even one whose rotation is locked - but the Goat Ups
     *  and Caverns of Minos, steered by tilting it, stay upright unless there is a controller. */
    private int orientation() {
        String all = String.join(" ", getArguments());
        if (all.contains("minotaurrescue.ipa") || all.contains("minotron2112.ipa") || all.contains("deflex.ipa"))
            return ActivityInfo.SCREEN_ORIENTATION_SENSOR_LANDSCAPE;
        if ((all.contains("goatup") || all.contains("cavernsofminos.ipa")) && !controller()) return ActivityInfo.SCREEN_ORIENTATION_PORTRAIT;
        return ActivityInfo.SCREEN_ORIENTATION_FULL_SENSOR;
    }

    private static boolean controller() {
        for (int id : InputDevice.getDeviceIds()) {
            InputDevice d = InputDevice.getDevice(id);
            if (d != null && !d.isVirtual() && d.supportsSource(InputDevice.SOURCE_GAMEPAD)) return true;
        }
        return false;
    }

    /** Back, before SDL makes a key of it: the button, and the swipe (which comes as the key too: see the manifest). */
    @Override
    public boolean dispatchKeyEvent(KeyEvent e) {
        boolean pad = (e.getSource() & InputDevice.SOURCE_GAMEPAD) == InputDevice.SOURCE_GAMEPAD;
        if (e.getKeyCode() != KeyEvent.KEYCODE_BACK || pad) return super.dispatchKeyEvent(e);
        if (e.getAction() == KeyEvent.ACTION_DOWN && e.getRepeatCount() == 0) back();
        return true;
    }

    @Override
    public void onBackPressed() { back(); }

    private void back() {
        long now = SystemClock.uptimeMillis();
        if (now - lastBack < 1500) {
            SDLActivity.nativeSendQuit();
            // (a game that does not answer is still left)
            getWindow().getDecorView().postDelayed(this::finish, 1500);
            return;
        }
        lastBack = now;
        // (some leave at the first one: then it says nothing)
        getWindow().getDecorView().postDelayed(() -> {
            if (!isFinishing()) Toast.makeText(this, "Back again: return to the launcher", Toast.LENGTH_SHORT).show();
        }, 350);
        SDLActivity.onNativeKeyDown(KeyEvent.KEYCODE_ESCAPE);
        getWindow().getDecorView().postDelayed(() -> SDLActivity.onNativeKeyUp(KeyEvent.KEYCODE_ESCAPE), 80);
    }

    @Override
    protected void onDestroy() {
        super.onDestroy();
        if (isFinishing()) Process.killProcess(Process.myPid());
    }
}
