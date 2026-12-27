// Les deux téléchargements de démarrage utilisent chacun 5 connexions au plus.
// Les cartes prennent le relais après la création du jeu. Les livrets sont à la demande.
window.webAssets = (() => {
    const progress = new Map();
    // Garder les images hors du petit cache HTTP de certains navigateurs.
    // Si le stockage est bloqué ou plein, le jeu fonctionne toujours en réseau.
    async function openImages() {
        try {
            const cache = await caches.open("boss-monster-images-v1");
            const current = new Set(["cards", "rules"].flatMap(key =>
                webManifest[key].parts.map(([path]) => new URL(path, document.baseURI).href)));
            for (const request of await cache.keys()) {
                if (!current.has(request.url)) await cache.delete(request);
            }
            return cache;
        } catch {
            return null;
        }
    }

    let images;
    async function getBlock(url, integrity, cache) {
        if (cache) {
            const hit = await cache.match(url).catch(() => null);
            if (hit) return hit;
        }
        const signal = AbortSignal.timeout ? AbortSignal.timeout(90000) : undefined;
        const response = await fetch(url, {integrity, signal, cache: cache ? "no-store" : "default"});
        if (!response.ok) throw new Error(url + " HTTP " + response.status);
        if (cache) cache.put(url, response.clone()).catch(() => {});
        return response;
    }

    async function read(name, tracker, concurrency, cache = null) {
        const {size, step, parts} = webManifest[name];
        const bytes = new Uint8Array(size);
        let next = 0;
        async function worker() {
            while (next < parts.length) {
                const index = next++;
                const [url, integrity] = parts[index];
                const response = await getBlock(url, integrity, cache);
                const block = new Uint8Array(await response.arrayBuffer());
                const offset = step * index;
                if (block.length !== Math.min(step, size - offset)) throw new Error("Incomplete: " + url);
                bytes.set(block, offset);
                tracker.loaded += block.length;
            }
        }
        try {
            await Promise.all(Array.from({length: Math.min(concurrency, parts.length)}, worker));
            return bytes.buffer;
        } finally {
            next = parts.length;
        }
    }

    return {
        has: name => Object.prototype.hasOwnProperty.call(webManifest, name),
        async boot(name, tracker, raw) {
            const buffer = await read(name, tracker, 5);
            tracker.done = true;
            return raw ? new Response(buffer, {headers: {"Content-Type": "application/wasm"}}) : buffer;
        },
        start(name) {
            if (progress.has(name) && !progress.get(name).failed) return;
            const state = {loaded: 0};
            progress.set(name, state);
            if (!images) images = openImages();
            images.then(cache => read(name, state, 8, cache)).then(buffer => {
                engine.copyToFS("/" + name + ".zip", buffer);
                state.done = true;
            }).catch(error => {
                state.failed = true;
                console.error("Pack " + name, error);
            });
        },
        percent(name) {
            const state = progress.get(name);
            if (!state) return 0;
            if (state.failed) return -1;
            return state.done ? 100 : Math.floor(99 * state.loaded / webManifest[name].size);
        },
    };
})();
