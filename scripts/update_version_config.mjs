import { readFileSync } from 'node:fs';
import { homedir } from 'node:os';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const ALLOWED_HOSTS = new Set([
  'github.com',
  'firebasestorage.googleapis.com',
  'cycleapps-nata.web.app',
  'cycleapps-nata.firebaseapp.com',
]);

// Canonical strict allowlist regexes matching lib/data/app_updater_service.dart
const GITHUB_APK_PATH_REGEX =
  /^\/m3n54\/cycleapps\/releases\/download\/[a-z0-9._-]+\/[a-z0-9._-]+\.apk$/;
const FIREBASE_STORAGE_APK_PATH_REGEX =
  /^\/v0\/b\/cycleapps-nata\.firebasestorage\.app\/o\/(?:[a-z0-9._-]+|%2f)+\.apk$/;
const HOSTING_APK_PATH_REGEX =
  /^\/(?:[a-z0-9_-]+\/)*[a-z0-9._-]+\.apk$/;

const SHA256_REGEX = /^[a-fA-F0-9]{64}$/;

function verifyVersionParity(versionName, versionCode) {
  const rootDir = resolve(dirname(fileURLToPath(import.meta.url)), '..');

  // 1. Fail-closed check against pubspec.yaml
  const pubspecSrc = readFileSync(join(rootDir, 'pubspec.yaml'), 'utf8');
  const pubspecMatch = pubspecSrc.match(/^version:\s*([^\s+]+)\+(\d+)/m);
  if (!pubspecMatch) {
    console.error('Error: Tidak dapat membaca field version dari pubspec.yaml.');
    process.exit(1);
  }
  const pubspecVer = pubspecMatch[1];
  const pubspecCode = Number.parseInt(pubspecMatch[2], 10);
  if (pubspecVer !== versionName || pubspecCode !== versionCode) {
    console.error(
      `Error: Ketidakcocokan versi pubspec.yaml! Target rilis ${versionName}+${versionCode}, ` +
        `sedangkan pubspec.yaml masih ${pubspecVer}+${pubspecCode}.`,
    );
    process.exit(1);
  }

  // 2. Fail-closed check against lib/data/app_updater_service.dart fallback constants
  const updaterSrc = readFileSync(
    join(rootDir, 'lib', 'data', 'app_updater_service.dart'),
    'utf8',
  );
  const verMatch = updaterSrc.match(/APP_VERSION',\s*defaultValue:\s*'([^']+)'/);
  const codeMatch = updaterSrc.match(/APP_VERSION_CODE',\s*defaultValue:\s*(\d+)/);
  if (!verMatch || !codeMatch) {
    console.error(
      'Error: Tidak dapat memverifikasi konstanta APP_VERSION / APP_VERSION_CODE di lib/data/app_updater_service.dart.',
    );
    process.exit(1);
  }
  const dartVer = verMatch[1];
  const dartCode = Number.parseInt(codeMatch[1], 10);
  if (dartVer !== versionName || dartCode !== versionCode) {
    console.error(
      `Error: Ketidakcocokan versi! Target rilis ${versionName}+${versionCode}, ` +
        `sedangkan lib/data/app_updater_service.dart masih ${dartVer}+${dartCode}. ` +
        'Samakan keduanya sebelum rilis agar tidak terjadi infinite self-update loop.',
    );
    process.exit(1);
  }
}

function readPubspecVersion() {
  try {
    const rootDir = resolve(dirname(fileURLToPath(import.meta.url)), '..');
    const pubspec = readFileSync(join(rootDir, 'pubspec.yaml'), 'utf8');
    const match = pubspec.match(/^version:\s*([^\s+]+)\+(\d+)/m);
    if (match) {
      return {
        versionName: match[1],
        versionCode: Number.parseInt(match[2], 10),
      };
    }
  } catch (_) {
    // Fallback to explicit CLI args
  }
  return { versionName: '', versionCode: Number.NaN };
}

function splitInlineArg(rawArg) {
  const eqIndex = rawArg.indexOf('=');
  if (eqIndex === -1) return { flag: rawArg, inlineValue: null };
  return {
    flag: rawArg.slice(0, eqIndex),
    inlineValue: rawArg.slice(eqIndex + 1),
  };
}

function readArgValue(args, index, flagName, inlineValue) {
  if (inlineValue !== null) {
    if (!inlineValue.length) {
      console.error(`Error: Opsi ${flagName} memerlukan nilai.`);
      process.exit(1);
    }
    return { value: inlineValue, consumedNext: false };
  }
  if (index + 1 >= args.length || args[index + 1].startsWith('--')) {
    console.error(`Error: Opsi ${flagName} memerlukan nilai.`);
    process.exit(1);
  }
  return { value: args[index + 1], consumedNext: true };
}

function parseArgs() {
  const args = process.argv.slice(2);
  const pubspecDefaults = readPubspecVersion();
  const options = {
    versionCode: pubspecDefaults.versionCode,
    versionName: pubspecDefaults.versionName,
    releaseNotes: 'Pembaruan aplikasi Siklus.',
    downloadUrl: '',
    sha256: '',
    forceUpdate: false,
  };

  for (let i = 0; i < args.length; i++) {
    const { flag, inlineValue } = splitInlineArg(args[i]);
    switch (flag) {
      case '--versionCode': {
        const { value: raw, consumedNext } = readArgValue(
          args,
          i,
          '--versionCode',
          inlineValue,
        );
        if (consumedNext) i++;
        if (!/^\d+$/.test(raw)) {
          console.error(
            `Error: --versionCode harus bilangan bulat positif, diterima "${raw}".`,
          );
          process.exit(1);
        }
        options.versionCode = Number.parseInt(raw, 10);
        break;
      }
      case '--versionName': {
        const { value, consumedNext } = readArgValue(
          args,
          i,
          '--versionName',
          inlineValue,
        );
        if (consumedNext) i++;
        options.versionName = value.trim();
        break;
      }
      case '--downloadUrl': {
        const { value, consumedNext } = readArgValue(
          args,
          i,
          '--downloadUrl',
          inlineValue,
        );
        if (consumedNext) i++;
        options.downloadUrl = value.trim();
        break;
      }
      case '--sha256': {
        const { value, consumedNext } = readArgValue(
          args,
          i,
          '--sha256',
          inlineValue,
        );
        if (consumedNext) i++;
        options.sha256 = value.trim().toLowerCase();
        break;
      }
      case '--notes':
      case '--releaseNotes': {
        const { value, consumedNext } = readArgValue(
          args,
          i,
          flag,
          inlineValue,
        );
        if (consumedNext) i++;
        options.releaseNotes = value.trim();
        break;
      }
      case '--force':
        options.forceUpdate = true;
        break;
      case '--help':
      case '-h':
        console.log(`
Penggunaan:
  node scripts/update_version_config.mjs [options]

Opsi:
  --versionCode <int>       Nomor versi build Android (default dari pubspec.yaml)
  --versionName <string>    Label versi aplikasi (default dari pubspec.yaml)
  --downloadUrl <url>       URL HTTPS langsung ke file .apk pada host tepercaya (wajib)
  --sha256 <64-hex>         Checksum SHA-256 file .apk (wajib)
  --notes <string>          Catatan rilis pembaruan
  --force                   Paksa pengguna untuk update
        `);
        process.exit(0);
      default:
        console.error(`Error: Opsi tidak dikenal "${args[i]}". Gunakan --help.`);
        process.exit(1);
    }
  }

  validateOptions(options);
  return options;
}

function isTrustedDownloadUrl(rawUrl) {
  const trimmed = rawUrl.trim();
  if (!trimmed || /\s/.test(trimmed)) return false;

  const rawLower = trimmed.toLowerCase();
  if (
    rawLower.includes('\\') ||
    rawLower.includes('..') ||
    rawLower.includes('%2e') ||
    rawLower.includes('%5c') ||
    rawLower.includes('%25') ||
    rawLower.includes('%00')
  ) {
    return false;
  }

  let parsedUrl;
  try {
    parsedUrl = new URL(trimmed);
  } catch {
    return false;
  }

  const host = parsedUrl.hostname.toLowerCase();
  if (
    parsedUrl.protocol !== 'https:' ||
    parsedUrl.username ||
    parsedUrl.password ||
    (parsedUrl.port && parsedUrl.port !== '443') ||
    parsedUrl.hash ||
    !ALLOWED_HOSTS.has(host)
  ) {
    return false;
  }

  // Extract raw pathname before WHATWG URL normalization hides traversal segments
  const schemeEnd = trimmed.indexOf('://');
  if (schemeEnd === -1) return false;
  const pathStart = trimmed.indexOf('/', schemeEnd + 3);
  if (pathStart === -1) return false;
  const rawAfterHost = trimmed.slice(pathStart);
  const rawPath = rawAfterHost.split(/[?#]/)[0].toLowerCase();

  if (host === 'github.com') {
    if (parsedUrl.search) return false;
    return GITHUB_APK_PATH_REGEX.test(rawPath);
  }
  if (host === 'firebasestorage.googleapis.com') {
    return FIREBASE_STORAGE_APK_PATH_REGEX.test(rawPath);
  }
  if (parsedUrl.search) return false;
  return HOSTING_APK_PATH_REGEX.test(rawPath);
}

function validateOptions(options) {
  if (!Number.isInteger(options.versionCode) || options.versionCode <= 0) {
    console.error('Error: --versionCode harus bilangan bulat positif.');
    process.exit(1);
  }
  if (!options.versionName) {
    console.error('Error: --versionName wajib diisi.');
    process.exit(1);
  }
  if (!isTrustedDownloadUrl(options.downloadUrl)) {
    console.error(
      `Error: --downloadUrl wajib berupa URL HTTPS .apk yang kanonis dan tepercaya (${[...ALLOWED_HOSTS].join(', ')}).`,
    );
    process.exit(1);
  }
  if (!SHA256_REGEX.test(options.sha256)) {
    console.error('Error: --sha256 wajib berupa 64 karakter hex SHA-256.');
    process.exit(1);
  }
  verifyVersionParity(options.versionName, options.versionCode);
}

async function resolveAccessToken() {
  if (process.env.FIREBASE_ACCESS_TOKEN) {
    return process.env.FIREBASE_ACCESS_TOKEN.trim();
  }

  const xdgConfig = process.env.XDG_CONFIG_HOME || join(homedir(), '.config');
  const configPath = join(xdgConfig, 'configstore', 'firebase-tools.json');
  let configData;
  try {
    configData = JSON.parse(readFileSync(configPath, 'utf8'));
  } catch (err) {
    throw new Error(
      `Gagal membaca konfigurasi Firebase CLI (${configPath}): ${err.message}. ` +
        'Set FIREBASE_ACCESS_TOKEN (disarankan dari service account) atau jalankan `firebase login`.',
    );
  }

  const tokens = configData.tokens;
  const accessToken = tokens?.access_token;
  if (!accessToken) {
    throw new Error(
      'Token otentikasi tidak ditemukan. Set FIREBASE_ACCESS_TOKEN (disarankan dari service account) atau jalankan `firebase login`.',
    );
  }
  if (typeof tokens?.expires_at === 'number' && Date.now() >= tokens.expires_at) {
    throw new Error(
      'Token akses Firebase CLI sudah kedaluwarsa. Jalankan `firebase login --reauth` atau set FIREBASE_ACCESS_TOKEN baru.',
    );
  }
  return accessToken;
}

async function main() {
  const options = parseArgs();
  const projectId = process.env.FIREBASE_PROJECT_ID || 'cycleapps-nata';
  const accessToken = await resolveAccessToken();

  const payload = {
    fields: {
      versionCode: { integerValue: String(options.versionCode) },
      versionName: { stringValue: options.versionName },
      releaseNotes: { stringValue: options.releaseNotes },
      downloadUrl: { stringValue: options.downloadUrl },
      sha256: { stringValue: options.sha256 },
      forceUpdate: { booleanValue: options.forceUpdate },
    },
  };

  const url =
    `https://firestore.googleapis.com/v1/projects/${projectId}/databases/(default)/documents/app_config/version`;
  const response = await fetch(url, {
    method: 'PATCH',
    headers: {
      Authorization: `Bearer ${accessToken}`,
      'Content-Type': 'application/json',
    },
    body: JSON.stringify(payload),
    signal: AbortSignal.timeout(15_000),
  });

  if (!response.ok) {
    const errText = await response.text();
    console.error(`Gagal memperbarui Firestore (${response.status}): ${errText}`);
    process.exit(1);
  }

  const result = await response.json();
  console.log('✅ Dokumen app_config/version berhasil diperbarui di Firestore:');
  console.log(JSON.stringify(result.fields, null, 2));
}

main().catch((err) => {
  console.error(err);
  process.exit(1);
});
