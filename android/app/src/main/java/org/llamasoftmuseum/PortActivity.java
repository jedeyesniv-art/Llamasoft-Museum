package org.llamasoftmuseum;

import android.content.pm.ActivityInfo;
import android.content.res.Configuration;
import android.view.InputDevice;
import android.view.KeyEvent;
import org.libsdl.app.SDLActivity;

/**
 * Frogacuda's programs - Gridrunner++ Enhanced Edition and OpenMinotaur (third_party/grpp, third_party/openminotaur) -
 * which bring touch controls, menus and screen directions of their own: this does what their own activities do.
 * They share one libSDL3.so (ours are linked with theirs inside).
 */
public final class PortActivity extends ProgramActivity {
    private static final int GRPP_ORIENTATION = 0x8052;   // (GridrunnerActivity.java's)
    private volatile int grppOrientation = 3;

    static boolean runs(String program) { return program.equals("grpp_enhanced") || program.equals("openminotaur"); }

    @Override
    protected String[] getLibraries() { return new String[] { "SDL3", program() }; }

    // called by OpenMinotaur: turn with the phone, unless it was started on its side with a pad
    public boolean usesPortableDisplayDefaults() {
        if (!getPackageManager().hasSystemFeature("android.hardware.touchscreen")) return false;
        for (int id : InputDevice.getDeviceIds()) {
            InputDevice d = InputDevice.getDevice(id);
            if (d != null && (d.supportsSource(InputDevice.SOURCE_GAMEPAD) || d.supportsSource(InputDevice.SOURCE_JOYSTICK))) return false;
        }
        return true;
    }

    @Override
    public void setOrientationBis(int w, int h, boolean resizable, String hint) {
        runOnUiThread(() -> {
            if (program().equals("grpp_enhanced")) { applyGrpp(); return; }
            if (hint != null && hint.contains("MinotaurLocked")) {
                boolean landscape = hint.contains("LandscapeLeft");
                boolean now = getResources().getConfiguration().orientation == Configuration.ORIENTATION_LANDSCAPE;
                setRequestedOrientation(landscape == now ? ActivityInfo.SCREEN_ORIENTATION_LOCKED
                    : landscape ? ActivityInfo.SCREEN_ORIENTATION_LANDSCAPE : ActivityInfo.SCREEN_ORIENTATION_PORTRAIT);
                return;
            }
            boolean across = hint != null && hint.contains("Landscape"), up = hint != null && hint.contains("Portrait");
            setRequestedOrientation(across && !up ? ActivityInfo.SCREEN_ORIENTATION_SENSOR_LANDSCAPE
                : up && !across ? ActivityInfo.SCREEN_ORIENTATION_SENSOR_PORTRAIT : ActivityInfo.SCREEN_ORIENTATION_FULL_USER);
        });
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
