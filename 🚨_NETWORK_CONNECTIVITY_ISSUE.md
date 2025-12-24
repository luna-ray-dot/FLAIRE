# 🚨 Network Connectivity Issue Detected

## Problem
Your device/emulator has **NO INTERNET CONNECTION** or DNS resolution is failing.

### Evidence:
```
UnknownHostException: Unable to resolve host "firestore.googleapis.com"
android.system.GaiException: android_getaddrinfo failed: EAI_NODATA
```

## Root Cause
The app cannot connect to Firebase services because:
1. **No WiFi/Data**: The emulator or device lacks internet access.
2. **DNS Failure**: The DNS server cannot resolve `firestore.googleapis.com`.
3. **Firewall/Proxy**: A firewall or proxy is blocking Firebase domains.

## Solutions (Try in Order)

### 1. **Check Emulator Internet** (Most Likely)
If using Android Emulator:
```bash
# Open emulator settings
# Go to: Settings > Network & Internet > Internet
# Ensure WiFi is ON and connected
```

Or restart the emulator with network enabled:
```bash
# Stop current emulator
# Start with network:
emulator -avd <your_avd_name> -netdelay none -netspeed full
```

### 2. **Check Physical Device Connection**
If using a real device:
- Ensure WiFi or mobile data is enabled
- Try opening a browser and visiting `google.com` to confirm internet works

### 3. **DNS Resolution Fix (Kali Linux)**
Your Kali system might have DNS issues. Try:
```bash
# Check if you can resolve DNS
ping firestore.googleapis.com

# If it fails, add Google DNS:
echo "nameserver 8.8.8.8" | sudo tee -a /etc/resolv.conf
echo "nameserver 8.8.4.4" | sudo tee -a /etc/resolv.conf

# Restart network
sudo systemctl restart NetworkManager
```

### 4. **Proxy/VPN Issues**
If behind a corporate network or VPN:
- Disable VPN temporarily
- Configure proxy settings in Android emulator

## Verify Fix
Once network is restored:
1. Restart the app: `flutter run`
2. Try image generation again
3. The Firestore errors should disappear

## Note on Deployment
The good news: **Functions deployed successfully!** ✅
```
✔ functions[geminiGenerateImage(us-central1)] Successful update operation.
✔ functions[generateImageWithImagen(us-central1)] Successful update operation.
```

The deployment worked, so the network issue is **only on your Android emulator/device**, not your Kali machine.
