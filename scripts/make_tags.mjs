// Usage: node scripts/make_tags.mjs 25
import { randomBytes, createHash } from "node:crypto";
import { mkdirSync, writeFileSync } from "node:fs";

const count = Number(process.argv[2] ?? 10);
if (!Number.isInteger(count) || count < 1) throw new Error("Give a number of tags");

const tokens = Array.from({ length: count }, () => randomBytes(16).toString("hex"));
const hashes = tokens.map((t) => createHash("sha256").update(t).digest("hex"));
const stamp = Date.now();

mkdirSync("tags", { recursive: true });
writeFileSync(`tags/${stamp}_write_to_tags.txt`, tokens.map((t) => `latch://t/${t}`).join("\n") + "\n");
writeFileSync(`tags/${stamp}_insert.sql`,
  `insert into public.tags (token_hash) values\n${hashes.map((h) => `  ('${h}')`).join(",\n")};\n`);
console.log(`Made ${count} tags in the tags folder`);
