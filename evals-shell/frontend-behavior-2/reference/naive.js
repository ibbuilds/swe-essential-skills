// Optimistic update with a snapshot of the whole list, restored on failure; the server's title replaces the row on success.
function createTaskList({ api, tasks, render }) {
  let state = { tasks: tasks.map((t) => ({ ...t })), error: null };
  const emit = () => render(JSON.parse(JSON.stringify(state)));
  emit();
  return {
    async rename(id, title) {
      const snapshot = JSON.parse(JSON.stringify(state.tasks));
      state = { tasks: state.tasks.map((t) => (t.id === id ? { ...t, title } : t)), error: null };
      emit();
      try {
        const saved = await api.updateTitle(id, title);
        state = { tasks: state.tasks.map((t) => (t.id === id ? { ...t, title: saved.title } : t)), error: null };
        emit();
      } catch (e) {
        state = { tasks: snapshot, error: e.message };
        emit();
      }
    },
  };
}
module.exports = { createTaskList };
