# iOS Safari Push Notifications Setup

## Requirements

iOS Safari push notifications require **iOS 16.4 or later** and have specific requirements that differ from desktop browsers.

## Key Differences from Desktop Browsers

1. **PWA Installation Required**: Push notifications only work when the web app is **added to the home screen** as a Progressive Web App (PWA)
2. **User Interaction Required**: The permission prompt must be triggered by a user action (e.g., button click)
3. **HTTPS Required**: Works via ngrok or proper HTTPS domains (localhost may have issues)

## Setup Instructions for iOS

### Step 1: Access the Demo via ngrok

Since iOS requires HTTPS, make sure you're accessing the app via ngrok:

```bash
# The ngrok URL should already be running, check docker-compose logs:
docker compose logs -f
```

Look for a line like:
```
Forwarding: https://xxxx-xx-xx-xx-xx.ngrok-free.app -> localhost:3000
```

### Step 2: Open in Safari on iOS

1. Open Safari on your iPhone/iPad
2. Navigate to your ngrok HTTPS URL (make sure to use `/index.html` if the root doesn't work)
3. **Do NOT use Chrome or Firefox on iOS** - only Safari supports push notifications on iOS

### Step 3: Add to Home Screen

This is the critical step for iOS!

1. Tap the **Share** button (square with arrow pointing up)
2. Scroll down and tap **"Add to Home Screen"**
3. Tap **"Add"** in the top right

<img src="https://support.apple.com/library/content/dam/edam/applecare/images/en_US/iOS/ios-17-iphone-15-pro-safari-add-to-home-screen.png" width="300" alt="Add to Home Screen">

### Step 4: Open the PWA

1. Go to your home screen
2. Find and tap the "VAPID Demo" icon
3. The app will open in **standalone mode** (no Safari UI)

### Step 5: Subscribe to Notifications

1. Enter a user ID
2. Tap **"Enable Push Notifications"**
3. You should see the iOS permission prompt
4. Tap **"Allow"**

### Step 6: Test Notifications

1. Use the admin interface or send a test notification
2. You should receive the notification **even when the app is closed**

## Troubleshooting

### "Enable Push Notifications" button does nothing

- Make sure you added the app to the home screen first
- Open the app from the home screen icon, not from Safari

### Permission prompt doesn't appear

- iOS requires the permission request to be triggered by a user action (button click)
- Check that you're running iOS 16.4 or later
- Make sure you're using the PWA from the home screen

### Notifications not received

- Check Settings → Notifications → VAPID Demo
- Make sure notifications are enabled
- Check that you're not in Do Not Disturb mode
- Verify the subscription was saved (check admin interface)

### Service Worker not registering

- PWAs must be opened from the home screen icon
- Check Safari → Settings → Advanced → Experimental Features
- Make sure "Service Workers" is enabled

## Verification Steps

### 1. Check PWA Installation

When properly installed, the app should:
- Open without Safari's address bar
- Display in the app switcher as "VAPID Demo"
- Have its own icon on the home screen

### 2. Check Service Worker

In the PWA (opened from home screen):
1. Safari can't access dev tools on iOS
2. Use the desktop Safari with iOS device debugging:
   - Connect iPhone to Mac
   - Safari → Develop → [Your iPhone] → [Your PWA]
   - Check Console for service worker logs

### 3. Verify Subscription

After subscribing:
1. Open the admin interface on desktop
2. Check that the subscription endpoint contains "apple" or "push.apple.com"
3. iOS uses Apple Push Notification service (APNs) as the push service

## Technical Notes

### iOS Push Service Endpoints

iOS Safari subscriptions use Apple's push service:
- Endpoint format: `https://web.push.apple.com/...`
- These are different from Chrome (FCM) or Firefox endpoints

### Encryption

iOS supports the same RFC 8291 aes128gcm encryption as other browsers.

### Service Worker Scope

The service worker registration in `/service-worker.js` works the same way on iOS when the app is installed as a PWA.

## Debugging Tips

### Console Logs

Since iOS Safari dev tools are limited, add extensive logging:

```javascript
console.log('[VAPID] Starting subscription...');
console.log('[VAPID] Service worker registered');
console.log('[VAPID] Subscription successful:', subscription);
```

### Test with Desktop Safari First

Test your PWA on macOS Safari first:
1. macOS Safari supports PWAs and push notifications
2. Better dev tools for debugging
3. Same WebKit engine as iOS

### Check Subscription Details

After subscribing on iOS, check the admin panel to see:
- Endpoint URL (should be push.apple.com)
- Public key (p256dh)
- Auth token

## Common Issues

### Issue: "Add to Home Screen" option missing

**Solution**: Make sure:
- You're using Safari (not Chrome or Firefox on iOS)
- The app has a valid `manifest.json`
- You're accessing via HTTPS (ngrok URL)

### Issue: Notifications work in Safari but not in PWA

**Solution**:
- Push notifications ONLY work in the installed PWA version
- They will NOT work when accessing the site in regular Safari
- You must use the home screen icon

### Issue: Permission prompt appears but subscription fails

**Solution**:
- Check server logs for errors
- Verify the VAPID public key is correct
- Check network tab for failed requests
- Ensure the subscription endpoint is being saved

## Resources

- [Safari Push Notifications](https://developer.apple.com/notifications/safari-push-notifications/)
- [iOS PWA Guide](https://developer.apple.com/documentation/webkit/push_api)
- [Web Push on iOS](https://webkit.org/blog/12945/meet-web-push/)

## Summary

For iOS push notifications to work:

1. ✅ iOS 16.4 or later
2. ✅ HTTPS (ngrok or real domain)
3. ✅ Add to home screen (PWA installation)
4. ✅ Open from home screen icon
5. ✅ User action triggers permission prompt
6. ✅ Notifications enabled in iOS Settings

Once these requirements are met, iOS push notifications work identically to desktop browsers!
