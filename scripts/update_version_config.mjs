import { readFileSync } from 'node:fs';
import { homedir } from 'node:os';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const ALLOWED_HOSTS = new Set([
  'github.com',
  'objects.githubusercontent.com',
  'release-assets.githubusercontent.com',
  'firebasestorage.googleapis.com',
  'storage.googleapis.com',
  'cycleapps-nata.web.app',
  'cycleapps-nata.firebaseapp.com',
]);

const SHA256_REGEX = /^[a-fA-F0-9]{64}$/;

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

function readNextArg(args, index, flagName) {
  if (index + 1 >= args.length || args[index + 1].startsWith('--')) {
    console.error(`Error: Opsi ${flagName} memerlukan nilai.`);
    process.exit(1);
  }
  return args[index + 1];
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
    switch (args[i]) {
      case '--versionCode': {
        const raw = readNextArg(args, i, '--versionCode');
        i++;
        if (!/^\d+$/.test(raw)) {
          console.error(`Error: --versionCode harus bilangan bulat positif, diterima "${raw}".`);
          process.exit(1);
        }
        options.versionCode = Number.parseInt(raw, 10);
        break;
      }
      case '--versionName':
        options.versionName = readNextArg(args, i, '--versionName').trim();
        i++;
        break;
      case '--downloadUrl':
        options.downloadUrl = readNextArg(args, i, '--downloadUrl').trim();
        i++;
        break;
      case '--sha256':
        options.sha256 = readNextArg(args, i, '--sha256').trim().toLowerCase();
        i++;
        break;
      case '--notes':
      case '--releaseNotes':
        options.releaseNotes = readNextArg(args, i, args[i]).trim();
        i++;
        break;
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

function validateOptions(options) {
  if (!Number.isInteger(options.versionCode) || options.versionCode <= 0) {
    console.error('Error: --versionCode harus bilangan bulat positif.');
    process.exit(1);
  }
  if (!options.versionName) {
    console.error('Error: --versionName wajib diisi.');
    process.exit(1);
  }
  let parsedUrl;
  try {
    parsedUrl = new URL(options.downloadUrl);
  } catch {
    console.error('Error: --downloadUrl wajib berupa URL HTTPS yang valid.');
    process.exit(1);
  }
  if (parsedUrl.protocol !== 'https:' || !ALLOWED_HOSTS.has(parsedUrl.hostname.toLowerCase())) {
    console.error(
      `Error: --downloadUrl harus HTTPS dan berada pada host tepercaya (${[...ALLOWED_HOSTS].join(', ')}).`,
    );
    process.exit(1);
  }
  if (!SHA256_REGEX.test(options.sha256)) {
    console.error('Error: --sha256 wajib berupa 64 karakter hex SHA-256.');
    process.exit(1);
  }
}

async function resolveAccessToken() {
  if (process.env.FIREBASE_ACCESS_TOKEN) {
    return process.env.FIREBASE_ACCESS_TOKEN.trim();
  }

  const configPath = join(homedir(), '.config', 'configstore', 'firebase-tools.json');
  const configData = JSON.parse(readFileSync(configPath, 'utf8'));
  const accessToken = configData.tokens?.access_token;
  if (!accessToken) {
    throw new Error(
      'Token otentikasi tidak ditemukan. Set FIREBASE_ACCESS_TOKEN (disarankan dari service account) atau jalankan `firebase login`.',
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
