import { Hono } from 'hono'

const app = new Hono<{ Bindings: Env }>()

// Health also proves the D1 binding works and migrations ran (expect 17 tables).
app.get('/health', async (c) => {
  const row = await c.env.DB.prepare(
    "SELECT count(*) AS tables FROM sqlite_master WHERE type = 'table' AND name NOT LIKE 'sqlite_%' AND name NOT LIKE '\\_%' ESCAPE '\\' AND name <> 'd1_migrations'"
  ).first<{ tables: number }>()
  return c.json({ ok: true, tables: row?.tables ?? 0 })
})

export default app
