// Admin Dashboard JavaScript

const API_BASE = window.location.origin;

// DOM Elements
const notificationForm = document.getElementById('notificationForm');
const sendStatus = document.getElementById('sendStatus');
const subscriptionsContainer = document.getElementById('subscriptionsContainer');
const totalSubsEl = document.getElementById('totalSubs');
const lastSentEl = document.getElementById('lastSent');
const refreshBtn = document.getElementById('refreshBtn');

// Load subscriptions on page load
window.addEventListener('load', () => {
    loadSubscriptions();
});

// Refresh button
refreshBtn.addEventListener('click', () => {
    loadSubscriptions();
});

// Load all subscriptions
async function loadSubscriptions() {
    try {
        const response = await fetch(`${API_BASE}/api/subscriptions`);
        const data = await response.json();

        if (data.success) {
            displaySubscriptions(data.subscriptions);
            totalSubsEl.textContent = data.count;
        } else {
            showError('Failed to load subscriptions');
        }
    } catch (error) {
        console.error('Error loading subscriptions:', error);
        showError(`Failed to load subscriptions: ${error.message}`);
    }
}

// Display subscriptions table
function displaySubscriptions(subscriptions) {
    if (subscriptions.length === 0) {
        subscriptionsContainer.innerHTML = `
            <div class="empty-state">
                <div class="empty-state-icon">📭</div>
                <h3>No Subscriptions Yet</h3>
                <p>Subscribe to push notifications from the <a href="/">demo page</a></p>
            </div>
        `;
        return;
    }

    const table = document.createElement('table');
    table.className = 'subscriptions-table';

    table.innerHTML = `
        <thead>
            <tr>
                <th>ID</th>
                <th>User ID</th>
                <th>Endpoint</th>
                <th>Created At</th>
            </tr>
        </thead>
        <tbody>
            ${subscriptions.map(sub => `
                <tr>
                    <td>${sub.id}</td>
                    <td><strong>${sub.user_id}</strong></td>
                    <td><div class="endpoint" title="${sub.endpoint}">${sub.endpoint}</div></td>
                    <td>${formatDate(sub.created_at)}</td>
                </tr>
            `).join('')}
        </tbody>
    `;

    subscriptionsContainer.innerHTML = '';
    subscriptionsContainer.appendChild(table);
}

// Handle notification form submission
notificationForm.addEventListener('submit', async (e) => {
    e.preventDefault();

    const targetUser = document.getElementById('targetUser').value.trim();
    const title = document.getElementById('notifTitle').value.trim();
    const message = document.getElementById('notifMessage').value.trim();
    const url = document.getElementById('notifUrl').value.trim();
    const icon = document.getElementById('notifIcon').value.trim();

    if (!title || !message) {
        showSendStatus('error', 'Title and message are required');
        return;
    }

    try {
        showSendStatus('info', 'Sending notification...');

        const payload = {
            title,
            message,
            url,
            icon
        };

        if (targetUser) {
            payload.user_id = targetUser;
        }

        const response = await fetch(`${API_BASE}/api/send-notification`, {
            method: 'POST',
            headers: {
                'Content-Type': 'application/json'
            },
            body: JSON.stringify(payload)
        });

        const result = await response.json();

        if (result.success) {
            showSendStatus('success',
                `✅ Notification sent successfully!\n` +
                `Total: ${result.total} | Succeeded: ${result.succeeded} | Failed: ${result.failed}`
            );

            // Update last sent time
            lastSentEl.textContent = new Date().toLocaleTimeString();

            // Clear form (except icon)
            document.getElementById('targetUser').value = '';
            document.getElementById('notifTitle').value = '';
            document.getElementById('notifMessage').value = '';
            document.getElementById('notifUrl').value = '/';

            // Show detailed results if any failed
            if (result.failed > 0 && result.results) {
                console.log('Notification results:', result.results);
                const failedEndpoints = result.results
                    .filter(r => !r.success)
                    .map(r => `${r.endpoint.substring(0, 50)}... (${r.error || 'Unknown error'})`)
                    .join('\n');

                if (failedEndpoints) {
                    console.warn('Failed notifications:\n', failedEndpoints);
                }
            }
        } else {
            showSendStatus('error', result.error || 'Failed to send notification');
        }
    } catch (error) {
        console.error('Error sending notification:', error);
        showSendStatus('error', `Error: ${error.message}`);
    }
});

// Helper functions
function showSendStatus(type, message) {
    sendStatus.className = `status ${type}`;
    sendStatus.textContent = message;
    sendStatus.style.display = 'block';

    if (type === 'success') {
        setTimeout(() => {
            sendStatus.style.display = 'none';
        }, 5000);
    }
}

function showError(message) {
    subscriptionsContainer.innerHTML = `
        <div class="status error" style="display: block;">
            ${message}
        </div>
    `;
}

function formatDate(dateString) {
    if (!dateString) return 'N/A';

    try {
        const date = new Date(dateString);
        return date.toLocaleString();
    } catch (e) {
        return dateString;
    }
}

// Auto-refresh subscriptions every 30 seconds
setInterval(() => {
    loadSubscriptions();
}, 30000);
