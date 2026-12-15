import fs from 'node:fs';
import path from 'node:path';
import zlib from 'node:zlib';

const SITE_DIR = process.cwd();
const REPO_ROOT = path.resolve(SITE_DIR, '..');
const SKILL_DIR = path.join(REPO_ROOT, 'skills', 'gpo-skill');
const OUT_DIR = path.join(SITE_DIR, 'public', 'downloads');

// Standard CRC-32 table
const crcTable = new Uint32Array(256);
for (let i = 0; i < 256; i++) {
  let c = i;
  for (let k = 0; k < 8; k++) {
    c = (c & 1) ? (0xedb88320 ^ (c >>> 1)) : (c >>> 1);
  }
  crcTable[i] = c >>> 0;
}

function crc32(buf) {
  let c = 0xffffffff;
  for (let i = 0; i < buf.length; i++) {
    c = crcTable[(c ^ buf[i]) & 0xff] ^ (c >>> 8);
  }
  return (c ^ 0xffffffff) >>> 0;
}

function collectFiles(dir, base = dir) {
  const entries = [];
  for (const item of fs.readdirSync(dir, { withFileTypes: true })) {
    const full = path.join(dir, item.name);
    if (item.isDirectory()) {
      entries.push(...collectFiles(full, base));
    } else if (item.isFile()) {
      const rel = path.relative(base, full).split(path.sep).join('/');
      entries.push({ rel, data: fs.readFileSync(full) });
    }
  }
  return entries.sort((a, b) => a.rel.localeCompare(b.rel));
}

function buildZip(files) {
  const localParts = [];
  const centralParts = [];
  let offset = 0;

  for (const { rel, data } of files) {
    const nameBuf = Buffer.from(rel, 'utf8');
    const compressed = zlib.deflateRawSync(data, { level: 9 });
    const crc = crc32(data);

    const local = Buffer.alloc(30 + nameBuf.length);
    local.writeUInt32LE(0x04034b50, 0); // local file header signature
    local.writeUInt16LE(20, 4);         // version needed
    local.writeUInt16LE(0x0800, 6);     // UTF-8 filename flag
    local.writeUInt16LE(8, 8);          // deflate
    local.writeUInt16LE(0, 10);         // mod time
    local.writeUInt16LE(0, 12);         // mod date
    local.writeUInt32LE(crc, 14);
    local.writeUInt32LE(compressed.length, 18);
    local.writeUInt32LE(data.length, 22);
    local.writeUInt16LE(nameBuf.length, 26);
    local.writeUInt16LE(0, 28);
    nameBuf.copy(local, 30);

    localParts.push(local, compressed);

    const central = Buffer.alloc(46 + nameBuf.length);
    central.writeUInt32LE(0x02014b50, 0); // central dir signature
    central.writeUInt16LE(20, 4);         // version made by
    central.writeUInt16LE(20, 6);         // version needed
    central.writeUInt16LE(0x0800, 8);     // UTF-8 filename flag
    central.writeUInt16LE(8, 10);         // deflate
    central.writeUInt16LE(0, 12);         // mod time
    central.writeUInt16LE(0, 14);         // mod date
    central.writeUInt32LE(crc, 16);
    central.writeUInt32LE(compressed.length, 20);
    central.writeUInt32LE(data.length, 24);
    central.writeUInt16LE(nameBuf.length, 28);
    central.writeUInt16LE(0, 30);
    central.writeUInt16LE(0, 32);
    central.writeUInt16LE(0, 34);
    central.writeUInt16LE(0, 36);
    central.writeUInt32LE(0, 38);
    central.writeUInt32LE(offset, 42);
    nameBuf.copy(central, 46);

    centralParts.push(central);
    offset += local.length + compressed.length;
  }

  const centralDir = Buffer.concat(centralParts);
  const eocd = Buffer.alloc(22);
  eocd.writeUInt32LE(0x06054b50, 0);
  eocd.writeUInt16LE(0, 4);
  eocd.writeUInt16LE(0, 6);
  eocd.writeUInt16LE(files.length, 8);
  eocd.writeUInt16LE(files.length, 10);
  eocd.writeUInt32LE(centralDir.length, 12);
  eocd.writeUInt32LE(offset, 16);
  eocd.writeUInt16LE(0, 20);

  return Buffer.concat([...localParts, centralDir, eocd]);
}

fs.mkdirSync(OUT_DIR, { recursive: true });

const skillFiles = collectFiles(SKILL_DIR);
const zipBuf = buildZip(skillFiles);
const zipPath = path.join(OUT_DIR, 'gpo-skill.zip');
fs.writeFileSync(zipPath, zipBuf);

const ps1Src = path.join(SKILL_DIR, 'scripts', 'Disable-IPv6RouterDiscovery.ps1');
const ps1Dest = path.join(OUT_DIR, 'Disable-IPv6RouterDiscovery.ps1');
fs.copyFileSync(ps1Src, ps1Dest);

console.log(`Built ${path.relative(SITE_DIR, zipPath)} (${skillFiles.length} files, ${zipBuf.length} bytes)`);
console.log(`Copied ${path.relative(SITE_DIR, ps1Dest)}`);
