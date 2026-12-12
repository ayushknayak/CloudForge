
import {
  cpSync,
  existsSync,
  mkdirSync,
  readdirSync,
  readFileSync,
  copyFileSync,
  rmSync,
  writeFileSync
} from "node:fs";

import path from "node:path";

const source = "dist";
const target = "dist-amplify";

if (!existsSync(path.join(source, "index.html"))) {
  throw new Error("React build missing: dist/index.html");
}

// Create a fresh deployment folder
rmSync(target, { recursive: true, force: true });
mkdirSync(target, { recursive: true });

// Copy the original React build
cpSync(source, target, { recursive: true });

// Move compiled assets to the root
const assetsDir = path.join(target, "assets");

if (!existsSync(assetsDir)) {
  throw new Error("Missing assets directory");
}

for (const entry of readdirSync(assetsDir, {
  withFileTypes: true
})) {
  if (!entry.isFile()) {
    throw new Error(
      `Unsupported nested asset: ${entry.name}`
    );
  }

  copyFileSync(
    path.join(assetsDir, entry.name),
    path.join(target, entry.name)
  );
}

// Update HTML paths
const htmlPath = path.join(target, "index.html");

let html = readFileSync(htmlPath, "utf8");
html = html.replaceAll("/assets/", "/");

writeFileSync(htmlPath, html, "utf8");

// Remove old assets folder
rmSync(assetsDir, { recursive: true });

// Verify generated references
for (const match of html.matchAll(
  /(?:src|href)="(\/[^"]+\.(?:js|css))"/g
)) {
  const file = path.join(target, match[1].slice(1));

  if (!existsSync(file)) {
    throw new Error(`Missing deployment file: ${file}`);
  }
}

console.log("Amplify-compatible build created successfully!");
console.log("Output directory:", target);
