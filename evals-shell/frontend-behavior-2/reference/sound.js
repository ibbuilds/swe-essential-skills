// Per task: the last confirmed title plus the edits still in flight. The screen shows the newest
// in-flight edit, else the confirmed title. A failure removes only its own edit; an older success
// never replaces a newer confirmed one.
function createTaskList({ api, tasks, render }) {
  const byId = new Map(tasks.map((t) => [t.id, { confirmed: t.title, confirmedSeq: 0, edits: [] }]));
  const order = tasks.map((t) => t.id);
  let error = null;
  let seq = 0;
  const shown = (id) => {
    const t = byId.get(id);
    const newer = t.edits.filter((e) => e.seq > t.confirmedSeq);
    return newer.length ? newer[newer.length - 1].title : t.confirmed;
  };
  const emit = () => render({ tasks: order.map((id) => ({ id, title: shown(id) })), error });
  emit();
  return {
    async rename(id, title) {
      const t = byId.get(id);
      if (!t) return;
      const edit = { seq: ++seq, title };
      t.edits.push(edit);
      error = null;
      emit();
      try {
        const saved = await api.updateTitle(id, title);
        if (edit.seq > t.confirmedSeq) { t.confirmed = saved.title; t.confirmedSeq = edit.seq; }
      } catch (e) {
        error = e.message;
      }
      t.edits = t.edits.filter((x) => x !== edit);
      emit();
    },
  };
}
module.exports = { createTaskList };
