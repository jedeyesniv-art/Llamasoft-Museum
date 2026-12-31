package org.llamasoftmuseum;

import android.app.ActivityManager;
import android.content.Intent;
import android.database.Cursor;
import android.net.Uri;
import android.os.Process;
import android.os.SystemClock;
import android.provider.OpenableColumns;
import java.io.ByteArrayOutputStream;
import java.io.InputStream;
import java.io.OutputStream;
import java.net.HttpURLConnection;
import java.net.URL;
import java.nio.charset.StandardCharsets;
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
            Intent i = program.equals("museum") ? new Intent().setClassName(this, "org.llamasoftmuseum.MuseumActivity")
                : new Intent(this, TouchHLEActivity.runs(program) ? TouchHLEActivity.class
                : PortActivity.runs(program) ? PortActivity.class : ProgramActivity.class);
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

    public String displayName(String uri) {
        try (Cursor c = getContentResolver().query(Uri.parse(uri), new String[] { OpenableColumns.DISPLAY_NAME }, null, null, null)) {
            if (c != null && c.moveToFirst() && c.getString(0) != null) return c.getString(0);
        } catch (Exception e) { /* it goes without a name */ }
        return "";
    }

    // ---- the updater (src/android/update_android.cpp) ----

    public WebGet webGet() { return new WebGet(); }
    public String appVersion() { return Installer.version(this); }
    public String installStatus() { return Installer.status(); }
    public String installApk(String path) { return Installer.install(this, new java.io.File(path)); }
    public boolean installAllowed() { return Installer.allowed(this); }
    public void installAsk() { Installer.ask(this); }
    public boolean metered() { return Installer.metered(this); }

    /** A short text from the web (post: sent to it), on the caller's own thread: its status, a new line, the text. 0: no answer. */
    public String web(String url, String post) {
        HttpURLConnection c = null;
        try {
            if (!url.startsWith("https://")) return "0\n";
            c = (HttpURLConnection) new URL(url).openConnection();
            c.setConnectTimeout(4000);
            c.setReadTimeout(4000);
            c.setUseCaches(false);
            c.setRequestProperty("User-Agent", "LlamasoftMuseum");
            if (post != null) {
                byte[] b = post.getBytes(StandardCharsets.UTF_8);
                c.setRequestMethod("POST");
                c.setRequestProperty("Content-Type", "text/plain; charset=utf-8");
                c.setDoOutput(true);
                c.setFixedLengthStreamingMode(b.length);
                try (OutputStream o = c.getOutputStream()) { o.write(b); }
            }
            int status = c.getResponseCode();
            ByteArrayOutputStream all = new ByteArrayOutputStream();
            try (InputStream in = status >= 400 ? c.getErrorStream() : c.getInputStream()) {
                byte[] b = new byte[8192];
                for (int n; in != null && all.size() < (1 << 20) && (n = in.read(b)) > 0; ) all.write(b, 0, n);
            }
            return status + "\n" + new String(all.toByteArray(), StandardCharsets.UTF_8);
        } catch (Exception e) {
            return "0\n";
        } finally {
            if (c != null) c.disconnect();
        }
    }

    private int pid() {
        ActivityManager m = (ActivityManager) getSystemService(ACTIVITY_SERVICE);
        List<ActivityManager.RunningAppProcessInfo> all = m.getRunningAppProcesses();
        if (all != null)
            for (ActivityManager.RunningAppProcessInfo p : all)
                if ((p.processName.equals(getPackageName() + ":program") || p.processName.equals(getPackageName() + ":museum"))) return p.pid;
        return 0;
    }

    // It ended - or its process died: Android then answers "cancelled".
    @Override
    protected void onActivityResult(int request, int result, Intent data) {
        if (request == PROGRAM) running = false;
        else super.onActivityResult(request, result, data);
    }
}
