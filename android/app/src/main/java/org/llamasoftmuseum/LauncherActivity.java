package org.llamasoftmuseum;

import android.app.ActivityManager;
import android.content.Intent;
import android.os.Process;
import android.os.SystemClock;
import java.util.List;

/** The launcher (liblauncher.so), which starts the other programs over itself. */
public class LauncherActivity extends ProgramActivity {
    private static final int PROGRAM = 0x4C4D;   // (above SDL's own request codes, which count from 0)
    private volatile boolean running = false;

    @Override
    protected String program() { return "launcher"; }

    // ---- called from C++ (src/android/shim.cpp), on SDL's thread ----

    public boolean startProgram(String program, String[] args) {
        killProgram();   // (the last game's process may still be on its way out: a new one must not land in it)
        for (long until = SystemClock.uptimeMillis() + 2000; pid() != 0 && SystemClock.uptimeMillis() < until; )
            SystemClock.sleep(20);
        running = true;
        runOnUiThread(() -> {
            Intent i = new Intent(this, ProgramActivity.class);
            i.putExtra("program", program);
            i.putExtra("args", args);
            startActivityForResult(i, PROGRAM);
        });
        return true;
    }

    public boolean programRunning() { return running; }

    public void killProgram() {
        int pid = pid();
        if (pid != 0) Process.killProcess(pid);
    }

    private int pid() {
        ActivityManager m = (ActivityManager) getSystemService(ACTIVITY_SERVICE);
        List<ActivityManager.RunningAppProcessInfo> all = m.getRunningAppProcesses();
        if (all != null)
            for (ActivityManager.RunningAppProcessInfo p : all)
                if (p.processName.equals(getPackageName() + ":program")) return p.pid;
        return 0;
    }

    // It ended - or its process died: Android then answers "cancelled".
    @Override
    protected void onActivityResult(int request, int result, Intent data) {
        if (request == PROGRAM) running = false;
        else super.onActivityResult(request, result, data);
    }
}
