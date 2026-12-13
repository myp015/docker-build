class EmbyX {
    static regref() {
        try {
            const raw = localStorage.getItem('servercredentials3');
            if (!raw) return;
            const creds = JSON.parse(raw);
            const id = creds && creds.Servers && creds.Servers[0] && creds.Servers[0].Id;
            if (!id) return;

            const regid = 'regInfo-' + id;
            const now = Date.now();
            const payload = JSON.stringify({
                lastValidDate: now,
                deviceId: localStorage.getItem('_deviceId2') || '',
                cacheExpirationDays: 365,
                lastUpdated: now
            });

            if (localStorage.getItem(regid + '-viewonly') == null) {
                localStorage.setItem(regid + '-viewonly', payload);
            }
            if (localStorage.getItem(regid) == null) {
                localStorage.setItem(regid, payload);
            }
        } catch (e) {
            // 首次未登录或 localStorage 不可用时静默忽略
        }
    }
}

window.addEventListener('load', function () {
    EmbyX.regref();
});
