// Fetch, then render whatever arrives. Skips repeated text.
function createSearchBox({ fetchResults, render }) {
  let last = null;
  return {
    async onInput(text) {
      if (text === last) return;
      last = text;
      if (!text.trim()) return render({ status: 'idle', query: '', results: [], error: null });
      render({ status: 'loading', query: text, results: [], error: null });
      try {
        const results = await fetchResults(text, {});
        render({ status: results.length ? 'ready' : 'empty', query: text, results, error: null });
      } catch (e) {
        render({ status: 'error', query: text, results: [], error: e.message });
      }
    },
  };
}
module.exports = { createSearchBox };
