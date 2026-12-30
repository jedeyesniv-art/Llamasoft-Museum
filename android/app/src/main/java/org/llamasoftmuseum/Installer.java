package org.llamasoftmuseum;

import android.app.Activity;
import android.app.PendingIntent;
import android.content.BroadcastReceiver;
import android.content.Context;
import android.content.Intent;
import android.content.IntentFilter;
import android.content.pm.PackageInfo;
import android.content.pm.PackageInstaller;
import android.content.pm.PackageManager;
import android.content.pm.Signature;
import android.net.ConnectivityManager;
import android.net.Uri;
import android.os.Build;
import android.provider.Settings;
import java.io.File;
import java.io.FileInputStream;
import java.io.InputStream;
import java.io.OutputStream;
import java.util.Arrays;
import java.util.HashSet;
import java.util.Set;

/** The updater's Android side (src/android/update_android.cpp): the downloaded .apk handed to the system's own installer. */
final class Installer {
    private static final String DONE = "org.llamasoftmuseum.INSTALL_STATUS";
    /** "": under way (the system asks the player); else why it did not happen. (When it does, this process is ended.) */
    private static volatile String status = "";
    private static BroadcastReceiver receiver;

    private Installer() {}

    static String status() { return status; }

    /** "" in the test copy (build.gradle testApp): then there is no updater - a release is another app to it. */
    static String version(Context c) {
        if (c.getPackageName().endsWith(".test")) return "";
        try {
            return c.getPackageManager().getPackageInfo(c.getPackageName(), 0).versionName;
        } catch (Exception e) {
            return "";
        }
    }

    static boolean allowed(Context c) { return c.getPackageManager().canRequestPackageInstalls(); }

    /** The settings page where the player lets this app install apps. */
    static void ask(Activity a) {
        a.runOnUiThread(() -> {
            try {
                a.startActivity(new Intent(Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES, Uri.parse("package:" + a.getPackageName())));
            } catch (Exception e) {
                android.util.Log.e("llamasoft", "install settings", e);
            }
        });
    }

    static boolean metered(Context c) {
        try {
            return ((ConnectivityManager) c.getSystemService(Context.CONNECTIVITY_SERVICE)).isActiveNetworkMetered();
        } catch (Exception e) {
            return false;
        }
    }

    /** "": the file is this app, newer, signed with the same key; else what is wrong. */
    static String check(Context c, File apk) {
        try {
            PackageManager m = c.getPackageManager();
            int flags = Build.VERSION.SDK_INT >= 28 ? PackageManager.GET_SIGNING_CERTIFICATES : PackageManager.GET_SIGNATURES;
            PackageInfo is = m.getPackageArchiveInfo(apk.getPath(), flags), was = m.getPackageInfo(c.getPackageName(), flags);
            if (is == null || !was.packageName.equals(is.packageName)) return "what came is not this app";
            if (is.versionCode <= was.versionCode) return "what came is not newer than this";
            // (some Androids give no certificates for a file: the installer itself refuses another key anyway)
            Set<Signature> a = signers(is), b = signers(was);
            if (!a.isEmpty() && !a.equals(b)) return "this copy was signed with another key: get the new one from its page";
            return "";
        } catch (Exception e) {
            return "the new version cannot be read";
        }
    }

    private static Set<Signature> signers(PackageInfo p) {
        Signature[] s = Build.VERSION.SDK_INT >= 28 ? (p.signingInfo == null ? null : p.signingInfo.getApkContentsSigners()) : p.signatures;
        return s == null ? new HashSet<>() : new HashSet<>(Arrays.asList(s));
    }

    /** On a thread of the caller's (a copy of the file is made). "": the system asks now; status() has the rest. */
    static String install(Activity a, File apk) {
        status = "";
        String wrong = check(a, apk);
        if (!wrong.isEmpty()) return wrong;
        PackageInstaller all = a.getPackageManager().getPackageInstaller();
        int id = -1;
        try {
            for (PackageInstaller.SessionInfo old : all.getMySessions()) all.abandonSession(old.getSessionId());
            PackageInstaller.SessionParams p = new PackageInstaller.SessionParams(PackageInstaller.SessionParams.MODE_FULL_INSTALL);
            p.setAppPackageName(a.getPackageName());
            p.setSize(apk.length());
            id = all.createSession(p);
            try (PackageInstaller.Session s = all.openSession(id)) {
                try (InputStream in = new FileInputStream(apk); OutputStream out = s.openWrite("museum", 0, apk.length())) {
                    byte[] b = new byte[1 << 18];
                    for (int n; (n = in.read(b)) > 0; ) out.write(b, 0, n);
                    s.fsync(out);
                }
                listen(a.getApplicationContext(), a);
                Intent i = new Intent(DONE).setPackage(a.getPackageName());
                int flags = PendingIntent.FLAG_UPDATE_CURRENT | (Build.VERSION.SDK_INT >= 31 ? PendingIntent.FLAG_MUTABLE : 0);
                s.commit(PendingIntent.getBroadcast(a, id, i, flags).getIntentSender());
            }
            return "";
        } catch (Exception e) {
            android.util.Log.e("llamasoft", "install", e);
            if (id >= 0) try { all.abandonSession(id); } catch (Exception x) { /* gone */ }
            return "the new version could not be handed to Android: is there enough free space?";
        }
    }

    private static void listen(Context c, Activity a) {
        if (receiver != null) c.unregisterReceiver(receiver);
        receiver = new BroadcastReceiver() {
            @Override
            public void onReceive(Context x, Intent i) {
                int is = i.getIntExtra(PackageInstaller.EXTRA_STATUS, PackageInstaller.STATUS_FAILURE);
                if (is == PackageInstaller.STATUS_PENDING_USER_ACTION) {
                    Intent ask = i.getParcelableExtra(Intent.EXTRA_INTENT);
                    try {
                        a.startActivity(ask);
                    } catch (Exception e) {
                        status = "Android's installer did not open";
                    }
                } else if (is == PackageInstaller.STATUS_FAILURE_ABORTED) status = "it was not installed";
                else if (is == PackageInstaller.STATUS_FAILURE_STORAGE) status = "there is not enough free space to install it";
                else if (is != PackageInstaller.STATUS_SUCCESS) {
                    String why = i.getStringExtra(PackageInstaller.EXTRA_STATUS_MESSAGE);
                    status = "Android would not install it" + (why == null ? "" : ": " + why);
                }
            }
        };
        IntentFilter f = new IntentFilter(DONE);
        if (Build.VERSION.SDK_INT >= 33) c.registerReceiver(receiver, f, Context.RECEIVER_NOT_EXPORTED);
        else c.registerReceiver(receiver, f);
    }
}
