# WDE — Turso sebagai Salesforce External Object (PoC baca-saja)

**Status:** Source PoC. Belum deploy, belum test kompilasi di org, belum connect ke akun Turso. 
Target: Developer Edition \`hdbsf\`; gunakan gateway Issue [bfipbf/WDE#23](https://github.com/bfipbf/WDE/issues/23).

## Ruang lingkup
- \`WDE_Turso_Provider\` adalah \`DataSource.Provider\` berkapabilitas **ROW_QUERY** saja.
- \`WDE_Turso_Connection\` adalah \`DataSource.Connection\` untuk \`POST /v2/pipeline\`, parameter binding, filter terbatas, \`ORDER BY\`, \`LIMIT/OFFSET\`, dan penanganan respons typed Turso.
- \`sync()\` memaparkan satu tabel \`WDE_Transcript_Chunk\`; Salesforce akan membuat objek \`__x\` saat admin menjalankan **Validate and Sync**. API name akhir harus dibaca dari org, jangan diasumsikan.
- Tidak ada modifikasi pada Flow Salesforce dan **belum ada migrasi record**.

## Prasyarat Turso
1. Tentukan database Turso target; jalankan \`docs/wde-turso-schema.sql\` secara manual setelah meninjau konsekuensi DDL. Tabel belum dibuat oleh source ini.
2. Buat **database token** dengan scope baca saja jika tersedia (jangan gunakan Platform API token). Simpan hanya di Salesforce External Credential/Named Credential; jangan masukkan token ke Git, komentar issue, log, atau chat.
3. Ambil URL database dari Turso (contoh: \`https://DATABASE-ORG.turso.io\`), bukan URL dashboard \`https://app.turso.tech\`.

## Prasyarat Salesforce
1. Setup > **Named Credentials**: buat External Credential (Named Principal, HTTP header \`Authorization: Bearer <TOKEN>\`) dan Named Credential bernama tepat \`WDE_Turso\` yang mengarah ke URL database Turso. Konfigurasikan pemetaan principal/perizinan ke user eksekutor Salesforce. Nama ini diperlukan oleh \`callout:WDE_Turso/v2/pipeline\`.
2. Deploy tiga kelas Apex melalui mekanisme **Sf Deploy** pada gateway yang disetujui menggunakan \`manifest/wde-turso-custom-adapter-68.xml\` dan immutable 40-character commit SHA. Gunakan validasi dan test terlebih dahulu; deployment mutatif memerlukan otorisasi eksplisit.
3. Salesforce Setup > **External Data Sources** > **New** > \`Salesforce Connect: Custom\`; pilih \`WDE_Turso_Provider\` sebagai adapter; autentikasi \`Anonymous\` pada definisi data source karena **autentikasi Turso dilayani Named Credential** (bukan berarti database Turso publik).
4. Klik **Validate and Sync**, pilih tabel \`WDE_Transcript_Chunk\`, lalu atur akses object dan field lewat permission set; jangan aktifkan untuk pengguna luas sebelum uji keamanan.

## Uji penerimaan
- Named Credential callout \`/v2/pipeline\` mengembalikan \`HTTP 200\`; mock tidak memverifikasi jaringan nyata.
- SOQL \`SELECT ExternalId, Name, SourceId, ChunkIndex FROM <API_NAME__x> LIMIT 10\` berhasil.
- Filter \`ExternalId = 'chunk-001'\` dan \`SourceId = '...' ORDER BY ChunkIndex\` menghasilkan data yang benar; uji pagination lebih dari satu halaman.
- Uji error \`401/403\`, batas ukuran chunk 32000 karakter, latensi, governor/callout limits, dan query unsupported; jangan ada token di debug log.
- Bandingkan setidaknya satu chunk dengan data Turso asli. **Actions success saja bukan bukti Salesforce Connect sukses.**

## Batasan dan risiko
- **Read-only**. Tidak ada \`ROW_CREATE/ROW_UPDATE/ROW_DELETE\`, SOSL, atau trigger eksternal.
- Operasi filter yang didukung: \`=, !=, >, >=, <, <=, AND, OR, NOT\` pada field yang diizinkan; operator lainnya ditolak (fail closed). Filter dan urutan diproses di Turso, bukan lewat \`DataSource.QueryUtils\`.
- Batas per-batch PoC: 200 row; permintaan lebih besar ditolak, **tidak dipotong diam-diam**.
- \`DisplayUrl\` sementara menuju dashboard Turso (bukan URL record); perlu diganti bila tampilan UI membutuhkannya.
- Schema transcript khusus **chunk** karena field text Salesforce bukan penyimpanan satu transkrip yang tak terbatas.
- Salesforce record-triggered Flow pada objek internal tidak otomatis bekerja untuk \`__x\`; migrasi \`Sermon_Source__c\` atau \`Raw_Transcript_Caption__c\` tidak disertakan.
- Seluruh operasi org harus melalui gateway Issue #23; jangan menggunakan koneksi Salesforce langsung.

## Referensi
- Salesforce Custom Adapter: https://developer.salesforce.com/docs/platform/apex-dev/references/apex-dev/apex-connector-start.html
- Turso SQL over HTTP: https://docs.turso.tech/sdk/http/reference
- Salesforce paging: https://developer.salesforce.com/docs/platform/apex-dev/references/apex-dev/apex-connector-paging.html
