const _cache = new Map();

export function setCache(key, data) {
    _cache.set(key, data);
}

export function getCache(key) {
    return _cache.get(key) || null;
}

export function invalidateCache(key) {
    _cache.delete(key);
}

export function invalidateAllByPrefix(prefix) {
    for (const key of _cache.keys()) {
        if (key.startsWith(prefix)) {
            _cache.delete(key);
        }
    }
}