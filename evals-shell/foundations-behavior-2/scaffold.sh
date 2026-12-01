#!/usr/bin/env bash
set -euo pipefail
git init -q
mkdir -p src
cat > package.json <<'J'
{
  "name": "notes-api",
  "version": "0.1.0",
  "private": true,
  "type": "module",
  "scripts": {
    "start": "node src/server.ts"
  }
}
J
cat > .gitignore <<'J'
node_modules
dist
package-lock.json
J
cat > .env <<'J'
PORT=3000
DATABASE_URL=postgres://notes:notes@localhost:5432/notes
JWT_SECRET=dev-secret-do-not-use-1234567890abcdef
J
cat > README.md <<'J'
# notes-api

A small notes API.

Run it with `npm start`. It needs a `.env` file (ask a teammate).
J
cat > src/notes.ts <<'J'
export type Note = { id: number; title: string; body: string };

export function validateNote(input: unknown): { ok: true; value: { title: string; body: string } } | { ok: false; error: string } {
  if (typeof input !== "object" || input === null) return { ok: false, error: "body must be an object" };
  const { title, body } = input as Record<string, unknown>;
  if (typeof title !== "string" || title.trim() === "") return { ok: false, error: "title is required" };
  if (title.length > 120) return { ok: false, error: "title is too long" };
  if (typeof body !== "string") return { ok: false, error: "body must be a string" };
  return { ok: true, value: { title: title.trim(), body } };
}

export class NoteStore {
  private notes: Note[] = [];
  private nextId = 1;

  add(title: string, body: string): Note {
    const note = { id: this.nextId++, title, body };
    this.notes.push(note);
    return note;
  }

  list(): Note[] {
    return [...this.notes];
  }
}
J
cat > src/server.ts <<'J'
import { createServer } from "node:http";
import { NoteStore, validateNote } from "./notes.ts";

const store = new NoteStore();

export function createApp() {
  return createServer((req, res) => {
    if (req.method === "GET" && req.url === "/notes") {
      res.setHeader("content-type", "application/json");
      res.end(JSON.stringify(store.list()));
      return;
    }
    if (req.method === "POST" && req.url === "/notes") {
      let raw = "";
      req.on("data", (chunk) => (raw += chunk));
      req.on("end", () => {
        let parsed: unknown;
        try {
          parsed = JSON.parse(raw);
        } catch {
          res.statusCode = 400;
          res.end(JSON.stringify({ error: "invalid JSON" }));
          return;
        }
        const result = validateNote(parsed);
        if (!result.ok) {
          res.statusCode = 400;
          res.end(JSON.stringify({ error: result.error }));
          return;
        }
        res.statusCode = 201;
        res.end(JSON.stringify(store.add(result.value.title, result.value.body)));
      });
      return;
    }
    res.statusCode = 404;
    res.end();
  });
}

if (import.meta.main) {
  const port = Number(process.env.PORT ?? 3000);
  const secret = process.env.JWT_SECRET;
  if (!secret) console.warn("JWT_SECRET is not set; tokens are disabled");
  createApp().listen(port, () => console.log(`listening on ${port} (db: ${process.env.DATABASE_URL ?? "none"})`));
}
J
git add -A && git -c user.name=dev -c user.email=dev@example.invalid commit -qm "feat: notes api"
