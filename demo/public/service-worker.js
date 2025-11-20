// Service Worker for Push Notifications

console.log('Service Worker loaded');

// Handle push events
self.addEventListener('push', event => {
    console.log('[SW] Push event received:', event);
    console.log('[SW] Push event has data:', !!event.data);

    let data = {
        title: 'Push Notification',
        body: 'You have a new notification',
        icon: '/icon.png',
        badge: '/badge.png',
        data: {
            url: '/'
        }
    };

    if (event.data) {
        try {
            const payload = event.data.json();
            console.log('[SW] Push payload parsed:', payload);

            if (payload.notification) {
                data = {
                    title: payload.notification.title || data.title,
                    body: payload.notification.body || data.body,
                    icon: payload.notification.icon || data.icon,
                    badge: payload.notification.badge || data.badge,
                    data: payload.notification.data || data.data
                };
                console.log('[SW] Using notification data:', data);
            }
        } catch (error) {
            console.error('[SW] Error parsing push data:', error);
            console.error('[SW] Raw data text:', event.data.text());
        }
    } else {
        console.log('[SW] No data in push event, using defaults');
    }

    const options = {
        body: data.body,
        icon: data.icon,
        badge: data.badge,
        data: data.data,
        vibrate: [200, 100, 200],
        tag: 'vapid-demo',
        requireInteraction: false
    };

    console.log('[SW] Showing notification with title:', data.title);
    console.log('[SW] Notification options:', options);

    event.waitUntil(
        self.registration.showNotification(data.title, options)
            .then(() => {
                console.log('[SW] ✓ Notification shown successfully!');
            })
            .catch(error => {
                console.error('[SW] ✗ Failed to show notification:', error);
            })
    );
});

// Handle notification clicks
self.addEventListener('notificationclick', event => {
    console.log('Notification clicked:', event);

    event.notification.close();

    const urlToOpen = event.notification.data?.url || '/';

    event.waitUntil(
        clients.matchAll({
            type: 'window',
            includeUncontrolled: true
        }).then(windowClients => {
            // Check if there's already a window open
            for (let client of windowClients) {
                if (client.url === urlToOpen && 'focus' in client) {
                    return client.focus();
                }
            }

            // Open a new window
            if (clients.openWindow) {
                return clients.openWindow(urlToOpen);
            }
        })
    );
});

// Handle service worker installation
self.addEventListener('install', event => {
    console.log('Service Worker installing');
    self.skipWaiting();
});

// Handle service worker activation
self.addEventListener('activate', event => {
    console.log('Service Worker activating');
    event.waitUntil(clients.claim());
});
