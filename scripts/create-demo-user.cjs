/* Buat user demo seller via Admin API (secret key, server-side). */
const fs = require("fs");
const env = Object.fromEntries(
  fs.readFileSync("/home/z/my-project/umkm-id/.env", "utf8")
    .split("\n").filter(l => l.includes("=") && !l.startsWith("#"))
    .map(l => [l.slice(0, l.indexOf("=")).trim(), l.slice(l.indexOf("=") + 1).trim()])
);

const EMAIL = process.argv[2] || "demo-seller@umkm.id";
const PASSWORD = process.argv[3] || "DemoSeller123!";

(async () => {
  const res = await fetch(`${env.SUPABASE_URL}/auth/v1/admin/users`, {
    method: "POST",
    headers: {
      apikey: env.SUPABASE_SECRET_KEY,
      Authorization: `Bearer ${env.SUPABASE_SECRET_KEY}`,
      "Content-Type": "application/json",
    },
    body: JSON.stringify({
      email: EMAIL,
      password: PASSWORD,
      email_confirm: true,
      user_metadata: { full_name: "Demo Seller", phone: "081234567890" },
    }),
  });
  const body = await res.json();
  if (res.status === 422 && String(body.msg || "").includes("already")) {
    console.log("User demo sudah ada — lanjut login saja");
    return;
  }
  console.log("status:", res.status, "| id:", body.id ? body.id.slice(0, 8) + "…" : JSON.stringify(body).slice(0, 200));
})();
