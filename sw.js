// Eenvoudige service worker: maakt de app installeerbaar en laadt foto's/icoontjes sneller.
// Data (agenda, klussen) komt altijd vers van Supabase.
const CACHE = 'ons-huis-v2';   // hoger nummer = oude opgeslagen bestanden (bijv. het oude logo) worden opgeruimd
const FILES = ['./', './index.html', './manifest.json', './icons/icon-192.png', './icons/icon-512.png',
               './images/lente.jpg', './images/zomer.jpg', './images/herfst.jpg', './images/winter.jpg'];

// Eén ontbrekend bestand mag de installatie niet laten mislukken (met addAll gebeurt dat wel)
self.addEventListener('install', e => {
  e.waitUntil(caches.open(CACHE).then(c => Promise.all(FILES.map(f => c.add(f).catch(() => null)))));
  self.skipWaiting();
});
self.addEventListener('activate', e => {
  e.waitUntil(caches.keys().then(k => Promise.all(k.filter(x => x !== CACHE).map(x => caches.delete(x)))));
  self.clients.claim();
});
self.addEventListener('fetch', e => {
  const url = new URL(e.request.url);
  if (e.request.method !== 'GET' || url.origin !== location.origin) return;     // Supabase nooit cachen
  if (e.request.mode === 'navigate' || url.pathname.endsWith('.html') || url.pathname.endsWith('/')) {
    // pagina: eerst internet, anders de opgeslagen versie (ook zonder verbinding bruikbaar)
    e.respondWith(fetch(e.request).then(r => { const c = r.clone(); caches.open(CACHE).then(x => x.put(e.request, c)); return r; })
      .catch(() => caches.match(e.request).then(r => r || caches.match('./index.html'))));
  } else {
    // iconen en foto's: meteen uit het geheugen, en op de achtergrond vernieuwen (een nieuw logo komt zo bij het volgende bezoek)
    e.respondWith(caches.match(e.request).then(hit => {
      const net = fetch(e.request).then(r => { if (r && r.ok){ const c = r.clone(); caches.open(CACHE).then(x => x.put(e.request, c)); } return r; }).catch(() => hit);
      return hit || net;
    }));
  }
});
