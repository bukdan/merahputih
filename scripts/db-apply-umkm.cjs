/* db-apply-umkm.js — terapkan migrasi UMKM.id ke Supabase via pooler.
 * Pola pranuxt db-apply-schema.ts: idempotent, catat di _umkm_migrations, verifikasi. */
const fs = require("fs");
const path = require("path");
const { Client } = require("pg");

const ROOT = "/home/z/my-project/umkm-id";
const env = Object.fromEntries(
  fs.readFileSync(path.join(ROOT, ".env"), "utf8")
    .split("\n").filter(l => l.includes("=") && !l.startsWith("#"))
    .map(l => [l.slice(0, l.indexOf("=")).trim(), l.slice(l.indexOf("=") + 1).trim()])
);
const password = fs.existsSync("/tmp/db-password-ok.txt")
  ? fs.readFileSync("/tmp/db-password-ok.txt", "utf8").trim()
  : env.SUPABASE_DB_PASSWORD;

async function main() {
  const c = new Client({
    host: env.SUPABASE_DB_HOST, port: Number(env.SUPABASE_DB_PORT),
    user: env.SUPABASE_DB_USER, password, database: env.SUPABASE_DB_NAME,
    ssl: { rejectUnauthorized: false },
  });
  await c.connect();
  console.log("Terhubung ke Postgres pooler");

  await c.query(`
    create table if not exists public._umkm_migrations (
      name text primary key,
      applied_at timestamptz not null default now()
    )`);

  const dir = path.join(ROOT, "supabase", "migrations");
  const files = fs.readdirSync(dir).filter(f => f.endsWith(".sql")).sort();
  for (const file of files) {
    const done = await c.query("select 1 from public._umkm_migrations where name = $1", [file]);
    if (done.rowCount > 0) { console.log(`SKIP (sudah diterapkan): ${file}`); continue; }
    const sql = fs.readFileSync(path.join(dir, file), "utf8");
    process.stdout.write(`Terapkan ${file} (${(sql.length / 1024).toFixed(0)} KB) ... `);
    try {
      await c.query(sql);
      await c.query("insert into public._umkm_migrations(name) values ($1)", [file]);
      console.log("OK");
    } catch (e) { console.log("GAGAL\n" + e.message.slice(0, 400)); process.exit(1); }
  }

  const ver = await c.query(`
    select
      (select count(*) from pg_tables where schemaname='public' and tablename not like '\_%') as tables,
      (select count(*) from pg_tables where schemaname='public' and tablename not like '\_%' and rowsecurity) as rls,
      (select count(*) from public.provinces) as provinces,
      (select count(*) from public.cities) as cities,
      (select count(*) from public.store_themes) as themes,
      (select count(*) from public.subscription_plans) as plans,
      (select count(*) from public.reserved_store_slugs) as reserved`);
  const v = ver.rows[0];
  console.log(`VERIFIKASI: tabel=${v.tables} ber-RLS=${v.rls} provinsi=${v.provinces} kota=${v.cities} tema=${v.themes} paket=${v.plans} slug-reserved=${v.reserved}`);
  await c.end();
}
main().catch(e => { console.error(e.message); process.exit(1); });
