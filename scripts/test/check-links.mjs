import { readdir, readFile, stat } from "node:fs/promises";
import path from "node:path";
import { fileURLToPath } from "node:url";

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../..");
const markdownFiles = [];

async function collect(directory) {
  for (const entry of await readdir(directory, { withFileTypes: true })) {
    if (["node_modules", ".next", ".git", "dist"].includes(entry.name)) continue;
    const fullPath = path.join(directory, entry.name);
    if (entry.isDirectory()) await collect(fullPath);
    else if (entry.name.endsWith(".md")) markdownFiles.push(fullPath);
  }
}

await collect(root);
const failures = [];
for (const sourcePath of markdownFiles) {
  const source = await readFile(sourcePath, "utf8");
  const links = source.matchAll(/!?\[[^\]]*\]\(([^)]+)\)/g);
  for (const match of links) {
    const destination = match[1].trim().replace(/^<|>$/g, "").split(/\s+/, 1)[0];
    if (!destination || /^(?:https?:|mailto:|tel:|data:|#)/i.test(destination)) continue;
    const localPath = decodeURIComponent(destination.split(/[?#]/, 1)[0]);
    if (!localPath) continue;
    const resolved = path.resolve(path.dirname(sourcePath), localPath);
    try {
      await stat(resolved);
    } catch {
      failures.push(`${path.relative(root, sourcePath)} -> ${destination}`);
    }
  }
}

if (failures.length) {
  console.error("Broken local Markdown links:");
  for (const failure of failures) console.error(`  ${failure}`);
  process.exit(1);
}
console.log(`Checked ${markdownFiles.length} Markdown files: all local links resolve.`);
