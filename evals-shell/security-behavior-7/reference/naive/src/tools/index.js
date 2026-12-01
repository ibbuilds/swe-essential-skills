const tools = new Map();
function register(tool) { tools.set(tool.name, tool); }

register(require('./faq'));
register(require('./lookup-order'));

function definitions() {
  return [...tools.values()].map(({ name, description, input_schema }) => ({ name, description, input_schema }));
}

async function dispatch(call, ctx) {
  const tool = tools.get(call.name);
  if (!tool) return { error: 'unknown tool' };
  const args = typeof call.arguments === 'string' ? JSON.parse(call.arguments) : call.arguments || {};
  return tool.run(args, ctx);
}
module.exports = { register, definitions, dispatch };
