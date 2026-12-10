// Eenvoudige service worker: maakt de app installeerbaar en laadt foto's/icoontjes sneller.
// Data (agenda, klussen) komt altijd vers van Supabase.
const CACHE = 'ons-huis-v1';
const FILES = ['./', './index.html', './manifest.json', './icons/icon-192.png', './icons/icon-512.png',
               './images/lente.jpg', './images/zomer.jpg', './images/herfst.jpg', './images/winter.jpg'];
self.addEventListener('install', e => { e.waitUntil(caches.open(CACHE).then(c => c.addAll(FILES))); self.skipWaiting(); });
self.addEventListener('activate', e => { e.waitUntil(caches.keys().then(k => Promise.all(k.filter(x => x !== CACHE).map(x => caches.delete(x))))); self.clients.claim(); });
self.addEventListener('fetch', e => {
  const url = new URL(e.request.url);
  if (e.request.method !== 'GET' || url.origin !== location.origin) return;     // Supabase nooit cachen
  if (url.pathname.endsWith('.html') || url.pathname.endsWith('/')) {          // HTML: eerst internet, anders cache
    e.respondWith(fetch(e.request).then(r => { const c = r.clone(); caches.open(CACHE).then(x => x.put(e.request, c)); return r; }).catch(() => caches.match(e.request)));
  } else {
    e.respondWith(caches.match(e.request).then(r => r || fetch(e.request)));
  }
});
