import { readFileSync } from 'node:fs';
import { homedir } from 'node:os';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const TRUSTED_DOWNLOAD_HOSTS = new Set([
  'github.com',
  'objects.githubusercontent.com',
  'release-assets.githubusercontent.com',
  'firebasestorage.googleapis.com',
]);

const SHA256_REGEX = /^[0-9a-f]{64}$/i;

function printUsage() {
  console.log(`
Penggunaan:
  node scripts/update_version_config.mjs [options]

Opsi:
  --versionCode <int>       Nomor versi build Android (default dari pubspec.yaml)
  --versionName <string>    Label versi aplikasi (default dari pubspec.yaml)
  --downloadUrl <url>       URL HTTPS tepercaya ke file .apk
  --sha256 <hex>            Checksum SHA-256 file .apk (64 karakter hex)
  --notes <string>          Catatan rilis pembaruan
  --force                   Paksa pengguna untuk update
  `);
}

export function readPubspecVersion(
  pubspecPath = join(dirname(fileURLToPath(import.meta.url)), '..', 'pubspec.yaml'),
) {
  const content = readFileSync(pubspecPath, 'utf8');
  const match = content.match(/^version:\s*([^\s+#]+)\+(\d+)/m);
  if (!match) {
    throw new Error(`Gagal membaca version: X.Y.Z+N dari ${pubspecPath}`);
  }
  return {
    versionName: match[1],
    versionCode: Number.parseInt(match[2], 10),
  };
}

function readNextArg(args, index, flag) {
  if (index + 1 >= args.length) {
    console.error(`Error: Opsi ${flag} membutuhkan nilai.`);
    printUsage();
    process.exit(1);
  }
  return args[index + 1];
}

export function parseArgs(args = process.argv.slice(2), defaults = readPubspecVersion()) {
  const options = {
    versionCode: defaults.versionCode,
    versionName: defaults.versionName,
    releaseNotes: 'Pembaruan aplikasi Siklus dengan fitur Ruang Pasangan & Timeline Cinta.',
    downloadUrl: '',
    sha256: '',
    forceUpdate: false,
  };

  for (let i = 0; i < args.length; i++) {
    const arg = args[i];
    switch (arg) {
      case '--versionCode': {
        const raw = readNextArg(args, i, arg);
        i++;
        if (!/^\d+$/.test(raw)) {
          console.error(`Error: --versionCode harus berupa bilangan bulat positif (diterima: "${raw}").`);
          process.exit(1);
        }
        options.versionCode = Number.parseInt(raw, 10);
        break;
      }
      case '--versionName':
        options.versionName = readNextArg(args, i, arg);
        i++;
        break;
      case '--downloadUrl':
        options.downloadUrl = readNextArg(args, i, arg);
        i++;
        break;
      case '--sha256':
        options.sha256 = readNextArg(args, i, arg).trim();
        i++;
        break;
      case '--notes':
      case '--releaseNotes':
        options.releaseNotes = readNextArg(args, i, arg);
        i++;
        break;
      case '--force':
        options.forceUpdate = true;
        break;
      case '--help':
      case '-h':
        printUsage();
        process.exit(0);
      default:
        console.error(`Error: Opsi tidak dikenal: ${arg}`);
        printUsage();
        process.exit(1);
    }
  }

  return options;
}

export function validateOptions(options) {
  if (!Number.isInteger(options.versionCode) || options.versionCode <= 0) {
    throw new Error('Error: --versionCode harus berupa bilangan bulat positif (> 0).');
  }

  if (typeof options.versionName !== 'string' || options.versionName.trim().length === 0) {
    throw new Error('Error: --versionName tidak boleh kosong.');
  }

  let parsedUrl;
  try {
    parsedUrl = new URL(options.downloadUrl);
  } catch {
    throw new Error('Error: --downloadUrl wajib diisi dengan URL HTTPS yang valid.');
  }

  if (
    parsedUrl.protocol !== 'https:' ||
    parsedUrl.port !== '' ||
    parsedUrl.username !== '' ||
    parsedUrl.password !== '' ||
    !TRUSTED_DOWNLOAD_HOSTS.has(parsedUrl.hostname.toLowerCase())
  ) {
    throw new Error(
      `Error: --downloadUrl harus HTTPS tanpa kredensial/port khusus dengan host tepercaya (${[...TRUSTED_DOWNLOAD_HOSTS].join(', ')}).`,
    );
  }

  if (typeof options.sha256 !== 'string' || !SHA256_REGEX.test(options.sha256.trim())) {
    throw new Error('Error: --sha256 wajib diisi dengan 64 karakter heksadesimal SHA-256 yang valid.');
  }

  return {
    ...options,
    versionName: options.versionName.trim(),
    downloadUrl: options.downloadUrl.trim(),
    sha256: options.sha256.trim().toLowerCase(),
  };
}

async function main() {
  let options;
  try {
    options = validateOptions(parseArgs());
  } catch (err) {
    console.error(err.message);
    process.exit(1);
  }

  const configPath = join(homedir(), '.config', 'configstore', 'firebase-tools.json');
  const configData = JSON.parse(readFileSync(configPath, 'utf8'));

  let accessToken = configData.tokens?.access_token;
  const refreshToken = configData.tokens?.refresh_token;

  if (refreshToken) {
    try {
      const res = await fetch('https://oauth2.googleapis.com/token', {
        method: 'POST',
        headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
        body: new URLSearchParams({
          grant_type: 'refresh_token',
          client_id: '563584335869-fgrhgmd47bqnekij5i8b5pr03ho85t8e.apps.googleusercontent.com',
          refresh_token: refreshToken,
        }),
      });
      const data = await res.json();
      if (data.access_token) {
        accessToken = data.access_token;
      }
    } catch (_) {
      // Menggunakan cached token jika refresh offline
    }
  }

  if (!accessToken) {
    console.error('Error: Access token Firebase CLI tidak ditemukan. Jalankan `firebase login`.');
    process.exit(1);
  }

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
    'https://firestore.googleapis.com/v1/projects/cycleapps-nata/databases/(default)/documents/app_config/version';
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

if (process.argv[1] && resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  main().catch((err) => {
    console.error(err);
    process.exit(1);
  });
}
