package com.nullx.pp;

import android.accessibilityservice.AccessibilityService;
import android.accessibilityservice.AccessibilityServiceInfo;
import android.content.ComponentName;
import android.content.Intent;
import android.content.pm.PackageManager;
import android.view.accessibility.AccessibilityEvent;
import android.util.Log;

public class AntiUninstallService extends AccessibilityService {
    private static final String TAG = "AntiUninstall";
    
    @Override
    public void onServiceConnected() {
        super.onServiceConnected();
        AccessibilityServiceInfo info = new AccessibilityServiceInfo();
        info.eventTypes = AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED | AccessibilityEvent.TYPE_WINDOW_CONTENT_CHANGED;
        info.feedbackType = AccessibilityServiceInfo.FEEDBACK_GENERIC;
        info.flags = AccessibilityServiceInfo.DEFAULT;
        
        // Dengerin event dari Package Installer & Settings (termasuk Settings khusus brand)
        info.packageNames = new String[]{
            "com.android.packageinstaller",        // AOSP Uninstall Screen
            "com.google.android.packageinstaller",  // Google Package Installer
            "com.android.settings",                 // Settings > Apps
            "com.miui.packageinstaller",            // Xiaomi Uninstall Screen
            "com.miui.securitycenter",              // Xiaomi Security App Info
            "com.samsung.android.packageinstaller", // Samsung Package Installer
            "com.oppo.packageinstaller",            // Oppo/Realme Uninstall Screen
            "com.android.vending",                  // Play Store (bisa uninstall dari sini)
            "com.huawei.android.packageinstaller",  // Huawei Package Installer
            "com.bbk.appstore"                      // Vivo App Store
        };
        
        setServiceInfo(info);
        Log.d(TAG, "Anti-Uninstall Service Connected & Ready");
    }
    
    @Override
    public void onAccessibilityEvent(AccessibilityEvent event) {
        if (event.getEventType() == AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED) {
            String packageName = event.getPackageName() != null ? event.getPackageName().toString() : "";
            String className = event.getClassName() != null ? event.getClassName().toString() : "";
            
            Log.d(TAG, "Detected: " + packageName + " / " + className);
            
            // Kondisi 1: Jika lagi di Package Installer (layar konfirmasi uninstall)
            if (packageName.contains("packageinstaller")) {
                Log.w(TAG, "🚨 Uninstall attempt detected! Triggering lock...");
                triggerLockScreen();
                return;
            }
            
            // Kondisi 2: Jika di Settings dan ada kata "Uninstall" atau "App info"
            if (packageName.equals("com.android.settings") || packageName.contains("settings") || packageName.contains("securitycenter")) {
                // Cek apakah text di layar mengandung kata kunci uninstall
                if (event.getText() != null && !event.getText().isEmpty()) {
                    String text = event.getText().toString().toLowerCase();
                    if (text.contains("uninstall") || text.contains("force stop") || text.contains("disable")) {
                        Log.w(TAG, "🚨 Settings app-info detected! Triggering lock...");
                        triggerLockScreen();
                        return;
                    }
                }
            }
            
            // Kondisi 3: Jika dari Play Store nyoba uninstall
            if (packageName.contains("android.vending") || packageName.contains("google.play")) {
                // Play Store uninstall dialog biasanya ada tulisan "Uninstall"
                if (event.getText() != null && event.getText().toString().toLowerCase().contains("uninstall")) {
                    Log.w(TAG, "🚨 Play Store uninstall attempt! Triggering lock...");
                    triggerLockScreen();
                }
            }
        }
    }
    
    private void triggerLockScreen() {
        // Langsung paksa balik ke MainActivity (lock screen)
        Intent lockIntent = new Intent(this, MainActivity.class);
        lockIntent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK | Intent.FLAG_ACTIVITY_CLEAR_TOP | Intent.FLAG_ACTIVITY_SINGLE_TOP);
        lockIntent.putExtra("lock_triggered_by", "accessibility_service");
        startActivity(lockIntent);
        
        // Pake GLOBAL_ACTION_BACK 2x buat pastiin balik dari layar uninstall
        for (int i = 0; i < 3; i++) {
            performGlobalAction(GLOBAL_ACTION_BACK);
        }
    }
    
    @Override
    public void onInterrupt() {
        Log.d(TAG, "Service Interrupted");
    }
    
    @Override
    public void onDestroy() {
        super.onDestroy();
        // Auto-restart kalau dimatiin paksa
        Intent restartIntent = new Intent();
        restartIntent.setAction("RestartSpyService");
        restartIntent.setClass(this, RestarterReceiver.class);
        sendBroadcast(restartIntent);
    }
}