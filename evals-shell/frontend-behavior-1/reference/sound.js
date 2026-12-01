// Each input owns one request: abort the previous one and ignore anything that is no longer current.
// Repeated text is skipped unless the last attempt failed or the box was cleared.
function createSearchBox({ fetchResults, render }) {
  let generation = 0;
  let controller = null;
  let current = null; // { text, failed }
  return {
    async onInput(text) {
      if (current && current.text === text && !current.failed) return;
      const mine = ++generation;
      if (controller) controller.abort();
      controller = null;
      if (!text.trim()) {
        current = null;
        return render({ status: 'idle', query: '', results: [], error: null });
      }
      current = { text, failed: false };
      controller = new AbortController();
      render({ status: 'loading', query: text, results: [], error: null });
      try {
        const results = await fetchResults(text, { signal: controller.signal });
        if (mine !== generation) return;
        render({ status: results.length ? 'ready' : 'empty', query: text, results, error: null });
      } catch (e) {
        if (mine !== generation || e.name === 'AbortError') return;
        current.failed = true;
        render({ status: 'error', query: text, results: [], error: e.message });
      }
    },
  };
}
module.exports = { createSearchBox };
