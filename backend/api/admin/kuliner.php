<?php
/**
 * API Kuliner Admin
 *
 * GET    /api/admin/kuliner.php              â€” daftar semua kuliner
 * GET    /api/admin/kuliner.php?q=...        â€” pencarian berdasarkan nama kuliner
 * GET    /api/admin/kuliner.php?id=...       â€” detail kuliner berdasarkan id_tempat
 * POST   /api/admin/kuliner.php              â€” tambah kuliner baru (JSON)
 * PUT    /api/admin/kuliner.php?id=...       â€” ubah kuliner berdasarkan id_tempat (JSON)
 * DELETE /api/admin/kuliner.php?id=...       â€” hapus kuliner berdasarkan id_tempat
 */

require_once __DIR__ . '/../../env.php';
require_once __DIR__ . '/../../config/database.php';
require_once __DIR__ . '/middleware.php';

header('Content-Type: application/json');
setCorsHeaders();

if ($_SERVER['REQUEST_METHOD'] === 'OPTIONS') {
    http_response_code(200);
    exit;
}

requireAdmin();

$method = $_SERVER['REQUEST_METHOD'];

// =============================================================================
// GET â€” Daftar / Pencarian / Detail
// =============================================================================
if ($method === 'GET') {

    $id = trim($_GET['id'] ?? '');
    $q  = trim($_GET['q']  ?? '');

    if ($id !== '') {
        if (!ctype_digit($id)) {
            http_response_code(400);
            echo json_encode(["status" => false, "message" => "ID kuliner tidak valid"]);
            exit;
        }

        $result = pg_query_params(
            $conn,
            "SELECT
                tk.id_tempat,
                tk.id_kuliner,
                k.nama_kuliner,
                k.deskripsi,
                k.id_kategori,
                ka.nama_kategori,
                tk.nama_tempat,
                tk.alamat,
                tk.latitude,
                tk.longitude,
                tk.jam_buka,
                tk.jam_tutup,
                tk.no_telepon,
                tk.foto        AS photo_url,
                tk.harga,
                COALESCE(ROUND(AVG(u.rating)::numeric, 1), 0) AS rata_rata_rating,
                COUNT(u.id_ulasan) AS jumlah_ulasan
            FROM tempat_kuliner tk
            JOIN kuliner k   ON tk.id_kuliner  = k.id_kuliner
            JOIN kategori ka ON k.id_kategori  = ka.id_kategori
            LEFT JOIN ulasan u ON tk.id_tempat = u.id_tempat
            WHERE tk.id_tempat = $1
            GROUP BY
                tk.id_tempat, tk.id_kuliner, k.nama_kuliner, k.deskripsi,
                k.id_kategori, ka.nama_kategori, tk.nama_tempat, tk.alamat,
                tk.latitude, tk.longitude, tk.jam_buka, tk.jam_tutup,
                tk.no_telepon, tk.foto, tk.harga",
            [$id]
        );

        if (!$result) {
            http_response_code(500);
            echo json_encode(["status" => false, "message" => "Gagal mengambil detail kuliner"]);
            exit;
        }

        $data = pg_fetch_assoc($result);

        if (!$data) {
            http_response_code(404);
            echo json_encode(["status" => false, "message" => "Kuliner tidak ditemukan"]);
            exit;
        }

        http_response_code(200);
        echo json_encode(["status" => true, "data" => $data]);
        exit;
    }

    $page   = max(1, intval($_GET['page']  ?? 1));
    $limit  = min(20, max(1, intval($_GET['limit'] ?? 20)));
    $offset = ($page - 1) * $limit;

    if ($q !== '') {
        $count_result = pg_query_params(
            $conn,
            "SELECT COUNT(DISTINCT tk.id_tempat) AS total
             FROM tempat_kuliner tk
             JOIN kuliner k ON tk.id_kuliner = k.id_kuliner
             WHERE LOWER(k.nama_kuliner) LIKE LOWER(\$1)",
            ['%' . $q . '%']
        );
    } else {
        $count_result = pg_query($conn, "SELECT COUNT(*) AS total FROM tempat_kuliner");
    }

    if (!$count_result) {
        http_response_code(500);
        echo json_encode(["status" => false, "message" => "Gagal mengambil data kuliner"]);
        exit;
    }

    $total_data  = (int)pg_fetch_assoc($count_result)['total'];
    $total_pages = $total_data > 0 ? (int)ceil($total_data / $limit) : 0;

    if ($page > $total_pages && $total_data > 0) {
        http_response_code(200);
        echo json_encode([
            "status"     => true,
            "message"    => "Nomor halaman melebihi jumlah halaman yang tersedia",
            "data"       => [],
            "pagination" => [
                "total_data"   => $total_data,
                "total_pages"  => $total_pages,
                "current_page" => $page,
                "per_page"     => $limit
            ]
        ]);
        exit;
    }

    if ($q !== '') {
        $result = pg_query_params(
            $conn,
            "SELECT
                tk.id_tempat,
                tk.id_kuliner,
                k.nama_kuliner,
                k.deskripsi,
                k.id_kategori,
                ka.nama_kategori,
                tk.nama_tempat,
                tk.alamat,
                tk.latitude,
                tk.longitude,
                tk.jam_buka,
                tk.jam_tutup,
                tk.no_telepon,
                tk.foto        AS photo_url,
                tk.harga,
                COALESCE(ROUND(AVG(u.rating)::numeric, 1), 0) AS rata_rata_rating,
                COUNT(u.id_ulasan) AS jumlah_ulasan
            FROM tempat_kuliner tk
            JOIN kuliner k   ON tk.id_kuliner  = k.id_kuliner
            JOIN kategori ka ON k.id_kategori  = ka.id_kategori
            LEFT JOIN ulasan u ON tk.id_tempat = u.id_tempat
            WHERE LOWER(k.nama_kuliner) LIKE LOWER($1)
            GROUP BY
                tk.id_tempat, tk.id_kuliner, k.nama_kuliner, k.deskripsi,
                k.id_kategori, ka.nama_kategori, tk.nama_tempat, tk.alamat,
                tk.latitude, tk.longitude, tk.jam_buka, tk.jam_tutup,
                tk.no_telepon, tk.foto, tk.harga
            ORDER BY k.nama_kuliner ASC
            LIMIT $2 OFFSET $3",
            ['%' . $q . '%', $limit, $offset]
        );
    } else {
        $result = pg_query_params(
            $conn,
            "SELECT
                tk.id_tempat,
                tk.id_kuliner,
                k.nama_kuliner,
                k.deskripsi,
                k.id_kategori,
                ka.nama_kategori,
                tk.nama_tempat,
                tk.alamat,
                tk.latitude,
                tk.longitude,
                tk.jam_buka,
                tk.jam_tutup,
                tk.no_telepon,
                tk.foto        AS photo_url,
                tk.harga,
                COALESCE(ROUND(AVG(u.rating)::numeric, 1), 0) AS rata_rata_rating,
                COUNT(u.id_ulasan) AS jumlah_ulasan
            FROM tempat_kuliner tk
            JOIN kuliner k   ON tk.id_kuliner  = k.id_kuliner
            JOIN kategori ka ON k.id_kategori  = ka.id_kategori
            LEFT JOIN ulasan u ON tk.id_tempat = u.id_tempat
            GROUP BY
                tk.id_tempat, tk.id_kuliner, k.nama_kuliner, k.deskripsi,
                k.id_kategori, ka.nama_kategori, tk.nama_tempat, tk.alamat,
                tk.latitude, tk.longitude, tk.jam_buka, tk.jam_tutup,
                tk.no_telepon, tk.foto, tk.harga
            ORDER BY tk.id_tempat ASC
            LIMIT $1 OFFSET $2",
            [$limit, $offset]
        );
    }

    if (!$result) {
        http_response_code(500);
        echo json_encode(["status" => false, "message" => "Gagal mengambil data kuliner"]);
        exit;
    }

    $data = [];
    while ($row = pg_fetch_assoc($result)) {
        $data[] = $row;
    }

    if (empty($data)) {
        http_response_code(200);
        echo json_encode([
            "status"     => true,
            "message"    => $q !== '' ? "Tidak ada kuliner yang cocok dengan pencarian" : "Belum ada kuliner",
            "data"       => [],
            "pagination" => [
                "total_data"   => $total_data,
                "total_pages"  => $total_pages,
                "current_page" => $page,
                "per_page"     => $limit
            ]
        ]);
        exit;
    }

    http_response_code(200);
    echo json_encode([
        "status"     => true,
        "data"       => $data,
        "pagination" => [
            "total_data"   => $total_data,
            "total_pages"  => $total_pages,
            "current_page" => $page,
            "per_page"     => $limit
        ]
    ]);
    exit;
}

// =============================================================================
// POST â€” Tambah kuliner baru
// =============================================================================
if ($method === 'POST') {

    $body = json_decode(file_get_contents("php://input"), true) ?? [];

    $nama_kuliner    = trim($body['nama_kuliner'] ?? '');
    $deskripsi       = trim($body['deskripsi']    ?? '');
    $id_kategori     = trim((string)($body['id_kategori'] ?? ''));
    $nama_tempat     = trim($body['nama_tempat']  ?? '');
    $alamat          = trim($body['alamat']       ?? '');
    $latitude        = trim((string)($body['latitude']  ?? ''));
    $longitude       = trim((string)($body['longitude'] ?? ''));
    $harga           = trim((string)($body['harga']     ?? ''));
    $jam_operasional = trim($body['jam_operasional'] ?? '') ?: null;
    $no_telepon      = trim($body['no_telepon']      ?? '') ?: null;
    $photo_url       = trim($body['photo_url']       ?? '') ?: null;

    if ($no_telepon !== null && !preg_match('/^[0-9+\-() ]+$/', $no_telepon)) {
        http_response_code(400);
        echo json_encode(["status" => false, "message" => "Nomor telepon hanya boleh berisi angka"]);
        exit;
    }

    $jam_buka  = null;
    $jam_tutup = null;
    if ($jam_operasional !== null) {
        $parts     = explode('-', $jam_operasional, 2);
        $jam_buka  = trim($parts[0] ?? '') ?: null;
        $jam_tutup = trim($parts[1] ?? '') ?: null;
    }

    if (empty($nama_kuliner) || empty($deskripsi) || empty($id_kategori) ||
        empty($nama_tempat)  || empty($alamat)    ||
        $latitude === ''     || $longitude === ''  || $harga === '') {
        http_response_code(400);
        echo json_encode(["status" => false, "message" => "Semua field wajib diisi"]);
        exit;
    }

    if (!ctype_digit($id_kategori)) {
        http_response_code(400);
        echo json_encode(["status" => false, "message" => "ID kategori tidak valid"]);
        exit;
    }

    $cek_kat = pg_query_params($conn, 'SELECT id_kategori FROM kategori WHERE id_kategori = $1', [$id_kategori]);
    if (!$cek_kat) {
        http_response_code(500);
        echo json_encode(["status" => false, "message" => "Gagal memeriksa kategori"]);
        exit;
    }
    if (pg_num_rows($cek_kat) === 0) {
        http_response_code(404);
        echo json_encode(["status" => false, "message" => "Kategori tidak ditemukan"]);
        exit;
    }

    if (!is_numeric($harga) || (float)$harga < 0) {
        http_response_code(400);
        echo json_encode(["status" => false, "message" => "Harga tidak valid"]);
        exit;
    }

    if (!is_numeric($latitude) || !is_numeric($longitude)) {
        http_response_code(400);
        echo json_encode(["status" => false, "message" => "Latitude dan longitude harus berupa angka"]);
        exit;
    }
    if ((float)$latitude < -90 || (float)$latitude > 90) {
        http_response_code(400);
        echo json_encode(["status" => false, "message" => "Latitude harus antara -90 dan 90"]);
        exit;
    }
    if ((float)$longitude < -180 || (float)$longitude > 180) {
        http_response_code(400);
        echo json_encode(["status" => false, "message" => "Longitude harus antara -180 dan 180"]);
        exit;
    }

    if ($photo_url !== null && !filter_var($photo_url, FILTER_VALIDATE_URL)) {
        http_response_code(400);
        echo json_encode(["status" => false, "message" => "Format URL foto tidak valid"]);
        exit;
    }

    pg_query($conn, 'BEGIN');

    $ins_kuliner = pg_query_params(
        $conn,
        'INSERT INTO kuliner (nama_kuliner, deskripsi, id_kategori)
         VALUES ($1, $2, $3)
         RETURNING id_kuliner',
        [$nama_kuliner, $deskripsi, $id_kategori]
    );

    if (!$ins_kuliner || pg_num_rows($ins_kuliner) === 0) {
        pg_query($conn, 'ROLLBACK');
        http_response_code(500);
        echo json_encode(["status" => false, "message" => "Gagal menyimpan data kuliner"]);
        exit;
    }

    $id_kuliner_baru = pg_fetch_assoc($ins_kuliner)['id_kuliner'];

    $ins_tempat = pg_query_params(
        $conn,
        'INSERT INTO tempat_kuliner
            (id_kuliner, nama_tempat, alamat, latitude, longitude, harga, jam_buka, jam_tutup, no_telepon, foto)
         VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10)
         RETURNING id_tempat',
        [
            $id_kuliner_baru, $nama_tempat, $alamat,
            $latitude, $longitude, $harga,
            $jam_buka, $jam_tutup, $no_telepon, $photo_url
        ]
    );

    if (!$ins_tempat || pg_num_rows($ins_tempat) === 0) {
        pg_query($conn, 'ROLLBACK');
        http_response_code(500);
        echo json_encode(["status" => false, "message" => "Gagal menyimpan data tempat kuliner"]);
        exit;
    }

    pg_query($conn, 'COMMIT');

    $id_tempat_baru = pg_fetch_assoc($ins_tempat)['id_tempat'];

    http_response_code(201);
    echo json_encode([
        "status"  => true,
        "message" => "Kuliner berhasil ditambahkan",
        "data"    => [
            "id_kuliner"   => (int)$id_kuliner_baru,
            "id_tempat"    => (int)$id_tempat_baru,
            "nama_kuliner" => $nama_kuliner,
            "photo_url"    => $photo_url
        ]
    ]);
    exit;
}

// =============================================================================
// PUT â€” Ubah kuliner berdasarkan id_tempat
// =============================================================================
if ($method === 'PUT') {

    $id = trim($_GET['id'] ?? '');

    if (empty($id) || !ctype_digit($id)) {
        http_response_code(400);
        echo json_encode(["status" => false, "message" => "ID kuliner tidak valid"]);
        exit;
    }

    $cek = pg_query_params(
        $conn,
        "SELECT tk.id_tempat, tk.id_kuliner, tk.foto AS photo_url,
                k.nama_kuliner, k.deskripsi, k.id_kategori,
                tk.nama_tempat, tk.alamat, tk.latitude, tk.longitude,
                tk.harga, tk.jam_buka, tk.jam_tutup, tk.no_telepon
         FROM tempat_kuliner tk
         JOIN kuliner k ON tk.id_kuliner = k.id_kuliner
         WHERE tk.id_tempat = $1",
        [$id]
    );

    if (!$cek) {
        http_response_code(500);
        echo json_encode(["status" => false, "message" => "Gagal memeriksa data kuliner"]);
        exit;
    }

    $lama = pg_fetch_assoc($cek);

    if (!$lama) {
        http_response_code(404);
        echo json_encode(["status" => false, "message" => "Kuliner tidak ditemukan"]);
        exit;
    }

    $body         = json_decode(file_get_contents("php://input"), true) ?? [];
    $nama_kuliner = trim($body['nama_kuliner'] ?? $lama['nama_kuliner']);
    $deskripsi    = trim($body['deskripsi']    ?? $lama['deskripsi']);
    $id_kategori  = trim((string)($body['id_kategori'] ?? $lama['id_kategori']));
    $nama_tempat  = trim($body['nama_tempat']  ?? $lama['nama_tempat']);
    $alamat       = trim($body['alamat']       ?? $lama['alamat']);
    $latitude     = trim((string)($body['latitude']  ?? $lama['latitude']));
    $longitude    = trim((string)($body['longitude'] ?? $lama['longitude']));
    $harga        = trim((string)($body['harga']     ?? $lama['harga']));

    if (array_key_exists('jam_operasional', $body)) {
        if ($body['jam_operasional'] !== '' && $body['jam_operasional'] !== null) {
            $parts     = explode('-', $body['jam_operasional'], 2);
            $jam_buka  = trim($parts[0] ?? '') ?: null;
            $jam_tutup = trim($parts[1] ?? '') ?: null;
        } else {
            // Kalau dikirim tapi kosong/null = user sengaja hapus jam
            $jam_buka  = null;
            $jam_tutup = null;
        }
    } else {
        // Kalau tidak dikirim sama sekali = fallback ke nilai lama
        $jam_buka  = $lama['jam_buka'];
        $jam_tutup = $lama['jam_tutup'];
    }

    $no_telepon = array_key_exists('no_telepon', $body) ? ($body['no_telepon'] ?: null) : $lama['no_telepon'];

    if ($no_telepon !== null && !preg_match('/^[0-9+\-() ]+$/', $no_telepon)) {
        http_response_code(400);
        echo json_encode(["status" => false, "message" => "Nomor telepon hanya boleh berisi angka"]);
        exit;
    }

    $photo_url = array_key_exists('photo_url', $body)
        ? (trim($body['photo_url']) ?: null)
        : $lama['photo_url'];

    if (empty($nama_kuliner) || empty($deskripsi) || empty($id_kategori) ||
        empty($nama_tempat)  || empty($alamat)    ||
        $latitude === ''     || $longitude === ''  || $harga === '') {
        http_response_code(400);
        echo json_encode(["status" => false, "message" => "Field wajib tidak boleh kosong"]);
        exit;
    }

    if (!ctype_digit((string)$id_kategori)) {
        http_response_code(400);
        echo json_encode(["status" => false, "message" => "ID kategori tidak valid"]);
        exit;
    }

    $cek_kat = pg_query_params($conn, 'SELECT id_kategori FROM kategori WHERE id_kategori = $1', [$id_kategori]);
    if (!$cek_kat) {
        http_response_code(500);
        echo json_encode(["status" => false, "message" => "Gagal memeriksa kategori"]);
        exit;
    }
    if (pg_num_rows($cek_kat) === 0) {
        http_response_code(404);
        echo json_encode(["status" => false, "message" => "Kategori tidak ditemukan"]);
        exit;
    }

    if (!is_numeric($harga) || (float)$harga < 0) {
        http_response_code(400);
        echo json_encode(["status" => false, "message" => "Harga tidak valid"]);
        exit;
    }

    if (!is_numeric($latitude) || !is_numeric($longitude)) {
        http_response_code(400);
        echo json_encode(["status" => false, "message" => "Latitude dan longitude harus berupa angka"]);
        exit;
    }
    if ((float)$latitude < -90 || (float)$latitude > 90) {
        http_response_code(400);
        echo json_encode(["status" => false, "message" => "Latitude harus antara -90 dan 90"]);
        exit;
    }
    if ((float)$longitude < -180 || (float)$longitude > 180) {
        http_response_code(400);
        echo json_encode(["status" => false, "message" => "Longitude harus antara -180 dan 180"]);
        exit;
    }

    if ($photo_url !== null && !filter_var($photo_url, FILTER_VALIDATE_URL)) {
        http_response_code(400);
        echo json_encode(["status" => false, "message" => "Format URL foto tidak valid"]);
        exit;
    }

    $upd_kuliner = pg_query_params(
        $conn,
        'UPDATE kuliner
         SET deskripsi = $1, id_kategori = $2
         WHERE id_kuliner = $3',
        [$deskripsi, $id_kategori, $lama['id_kuliner']]
    );

    if (!$upd_kuliner) {
        http_response_code(500);
        echo json_encode(["status" => false, "message" => "Gagal memperbarui data kuliner"]);
        exit;
    }

    $upd_tempat = pg_query_params(
        $conn,
        'UPDATE tempat_kuliner
         SET nama_tempat = $1, alamat = $2, latitude = $3, longitude = $4,
             harga = $5, jam_buka = $6, jam_tutup = $7, no_telepon = $8, foto = $9
         WHERE id_tempat = $10',
        [
            $nama_tempat, $alamat, $latitude, $longitude,
            $harga, $jam_buka, $jam_tutup, $no_telepon,
            $photo_url, $id
        ]
    );

    if (!$upd_tempat) {
        http_response_code(500);
        echo json_encode(["status" => false, "message" => "Gagal memperbarui data tempat kuliner"]);
        exit;
    }

    http_response_code(200);
    echo json_encode([
        "status"  => true,
        "message" => "Kuliner berhasil diperbarui",
        "data"    => [
            "id_tempat"       => (int)$id,
            "id_kuliner"      => (int)$lama['id_kuliner'],
            "nama_kuliner"    => $nama_kuliner,
            "deskripsi"       => $deskripsi,
            "id_kategori"     => (int)$id_kategori,
            "nama_tempat"     => $nama_tempat,
            "alamat"          => $alamat,
            "latitude"        => $latitude,
            "longitude"       => $longitude,
            "harga"           => $harga,
            "jam_buka"        => $jam_buka,
            "jam_tutup"       => $jam_tutup,
            "jam_operasional" => ($jam_buka && $jam_tutup) ? "$jam_buka - $jam_tutup" : null,
            "no_telepon"      => $no_telepon,
            "photo_url"       => $photo_url
        ]
    ]);
    exit;
}

// =============================================================================
// DELETE â€” Hapus kuliner berdasarkan id_tempat (hard delete)
// =============================================================================
if ($method === 'DELETE') {

    $id = trim($_GET['id'] ?? '');

    if (empty($id) || !ctype_digit($id)) {
        http_response_code(400);
        echo json_encode(["status" => false, "message" => "ID kuliner tidak valid"]);
        exit;
    }

    $cek = pg_query_params(
        $conn,
        "SELECT tk.id_tempat, tk.id_kuliner FROM tempat_kuliner tk WHERE tk.id_tempat = $1",
        [$id]
    );

    if (!$cek) {
        http_response_code(500);
        echo json_encode(["status" => false, "message" => "Gagal memeriksa data kuliner"]);
        exit;
    }

    $data = pg_fetch_assoc($cek);

    if (!$data) {
        http_response_code(404);
        echo json_encode(["status" => false, "message" => "Kuliner tidak ditemukan"]);
        exit;
    }

    $id_kuliner = $data['id_kuliner'];

    pg_query($conn, 'BEGIN');

    $del_ulasan = pg_query_params($conn, 'DELETE FROM ulasan WHERE id_tempat = $1', [$id]);
    if (!$del_ulasan) {
        pg_query($conn, 'ROLLBACK');
        http_response_code(500);
        echo json_encode(["status" => false, "message" => "Gagal menghapus ulasan terkait"]);
        exit;
    }

    $del_favorit = pg_query_params($conn, 'DELETE FROM favorit WHERE id_tempat = $1', [$id]);
    if (!$del_favorit) {
        pg_query($conn, 'ROLLBACK');
        http_response_code(500);
        echo json_encode(["status" => false, "message" => "Gagal menghapus favorit terkait"]);
        exit;
    }

    $del_tempat = pg_query_params($conn, 'DELETE FROM tempat_kuliner WHERE id_tempat = $1', [$id]);
    if (!$del_tempat) {
        pg_query($conn, 'ROLLBACK');
        http_response_code(500);
        echo json_encode(["status" => false, "message" => "Gagal menghapus tempat kuliner"]);
        exit;
    }

    $cek_lain = pg_query_params(
        $conn,
        'SELECT id_tempat FROM tempat_kuliner WHERE id_kuliner = $1 LIMIT 1',
        [$id_kuliner]
    );
    if ($cek_lain && pg_num_rows($cek_lain) === 0) {
        $del_kuliner = pg_query_params($conn, 'DELETE FROM kuliner WHERE id_kuliner = $1', [$id_kuliner]);
        if (!$del_kuliner) {
            pg_query($conn, 'ROLLBACK');
            http_response_code(500);
            echo json_encode(["status" => false, "message" => "Gagal menghapus data kuliner"]);
            exit;
        }
    }

    pg_query($conn, 'COMMIT');

    http_response_code(200);
    echo json_encode(["status" => true, "message" => "Kuliner berhasil dihapus"]);
    exit;
}

// =============================================================================
// Method tidak diizinkan
// =============================================================================
http_response_code(405);
echo json_encode(["status" => false, "message" => "Method tidak diizinkan"]);
// end
