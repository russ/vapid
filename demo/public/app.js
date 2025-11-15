// Push Notification Demo App

const API_BASE = window.location.origin;

let vapidPublicKey = null;
let currentSubscription = null;

// DOM Elements
const userIdInput = document.getElementById('userId');
const statusDiv = document.getElementById('status');
const subscribeBtn = document.getElementById('subscribeBtn');
const unsubscribeBtn = document.getElementById('unsubscribeBtn');
const testBtn = document.getElementById('testBtn');
const subscriptionInfo = document.getElementById('subscription-info');

// Initialize on page load
window.addEventListener('load', async () => {
    // Generate a random user ID if not set
    if (!userIdInput.value) {
        userIdInput.value = 'user_' + Math.random().toString(36).substr(2, 9);
    }

    // Check for service worker support
    if (!('serviceWorker' in navigator)) {
        showStatus('error', 'Service Workers are not supported in this browser');
        subscribeBtn.disabled = true;
        return;
    }

    if (!('PushManager' in window)) {
        showStatus('error', 'Push notifications are not supported in this browser');
        subscribeBtn.disabled = true;
        return;
    }

    try {
        // Register service worker
        const registration = await navigator.serviceWorker.register('/service-worker.js');
        console.log('Service Worker registered:', registration);

        // Get VAPID public key from server
        const response = await fetch(`${API_BASE}/api/vapid-public-key`);
        const data = await response.json();
        vapidPublicKey = data.public_key;
        console.log('VAPID Public Key loaded');

        // Check current subscription status
        currentSubscription = await registration.pushManager.getSubscription();
        updateUI();

    } catch (error) {
        console.error('Initialization error:', error);
        showStatus('error', `Initialization failed: ${error.message}`);
    }
});

// Subscribe to push notifications
subscribeBtn.addEventListener('click', async () => {
    const userId = userIdInput.value.trim();
    if (!userId) {
        showStatus('error', 'Please enter a User ID');
        return;
    }

    try {
        subscribeBtn.disabled = true;
        showStatus('info', 'Requesting notification permission...');

        // Request permission
        const permission = await Notification.requestPermission();
        if (permission !== 'granted') {
            showStatus('error', 'Notification permission denied');
            subscribeBtn.disabled = false;
            return;
        }

        // Get service worker registration
        const registration = await navigator.serviceWorker.ready;

        // Subscribe to push
        const subscription = await registration.pushManager.subscribe({
            userVisibleOnly: true,
            applicationServerKey: urlBase64ToUint8Array(vapidPublicKey)
        });

        currentSubscription = subscription;

        // Send subscription to server
        const response = await fetch(`${API_BASE}/api/subscribe`, {
            method: 'POST',
            headers: {
                'Content-Type': 'application/json'
            },
            body: JSON.stringify({
                user_id: userId,
                subscription: subscription.toJSON()
            })
        });

        const result = await response.json();

        if (result.success) {
            showStatus('success', '✅ Successfully subscribed to push notifications!');
            updateUI();
        } else {
            throw new Error(result.error || 'Subscription failed');
        }

    } catch (error) {
        console.error('Subscription error:', error);
        showStatus('error', `Subscription failed: ${error.message}`);
        subscribeBtn.disabled = false;
    }
});

// Unsubscribe from push notifications
unsubscribeBtn.addEventListener('click', async () => {
    try {
        if (!currentSubscription) {
            showStatus('error', 'No active subscription found');
            return;
        }

        unsubscribeBtn.disabled = true;
        showStatus('info', 'Unsubscribing...');

        // Unsubscribe from push manager
        await currentSubscription.unsubscribe();

        // Remove from server
        await fetch(`${API_BASE}/api/subscribe`, {
            method: 'DELETE',
            headers: {
                'Content-Type': 'application/json'
            },
            body: JSON.stringify({
                endpoint: currentSubscription.endpoint
            })
        });

        currentSubscription = null;
        showStatus('success', 'Successfully unsubscribed from notifications');
        updateUI();

    } catch (error) {
        console.error('Unsubscribe error:', error);
        showStatus('error', `Unsubscribe failed: ${error.message}`);
        unsubscribeBtn.disabled = false;
    }
});

// Send test notification
testBtn.addEventListener('click', async () => {
    const userId = userIdInput.value.trim();
    if (!userId) {
        showStatus('error', 'Please enter a User ID');
        return;
    }

    try {
        testBtn.disabled = true;
        showStatus('info', 'Sending test notification...');

        const response = await fetch(`${API_BASE}/api/test-notification`, {
            method: 'POST',
            headers: {
                'Content-Type': 'application/json'
            },
            body: JSON.stringify({
                user_id: userId
            })
        });

        const result = await response.json();

        if (result.success) {
            showStatus('success', `✅ Test notification sent! (${result.sent} succeeded, ${result.failed} failed)`);
        } else {
            showStatus('error', result.error || 'Failed to send test notification');
        }

        testBtn.disabled = false;

    } catch (error) {
        console.error('Test notification error:', error);
        showStatus('error', `Test failed: ${error.message}`);
        testBtn.disabled = false;
    }
});

// Helper functions
function showStatus(type, message) {
    statusDiv.className = `status ${type}`;
    statusDiv.textContent = message;
    statusDiv.style.display = 'block';
}

function updateUI() {
    if (currentSubscription) {
        subscribeBtn.style.display = 'none';
        unsubscribeBtn.style.display = 'block';
        testBtn.style.display = 'block';
        userIdInput.disabled = true;

        // Show subscription details
        subscriptionInfo.style.display = 'block';
        subscriptionInfo.innerHTML = `
            <strong>Subscription Active</strong><br>
            User ID: <code>${userIdInput.value}</code><br>
            <small>Endpoint: ${currentSubscription.endpoint.substring(0, 50)}...</small>
        `;
    } else {
        subscribeBtn.style.display = 'block';
        unsubscribeBtn.style.display = 'none';
        testBtn.style.display = 'none';
        userIdInput.disabled = false;
        subscriptionInfo.style.display = 'none';
    }
}

function urlBase64ToUint8Array(base64String) {
    const padding = '='.repeat((4 - base64String.length % 4) % 4);
    const base64 = (base64String + padding)
        .replace(/\-/g, '+')
        .replace(/_/g, '/');

    const rawData = window.atob(base64);
    const outputArray = new Uint8Array(rawData.length);

    for (let i = 0; i < rawData.length; ++i) {
        outputArray[i] = rawData.charCodeAt(i);
    }
    return outputArray;
}
