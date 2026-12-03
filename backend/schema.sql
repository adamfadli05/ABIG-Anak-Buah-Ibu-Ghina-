-- Mangan Yukkk — Database Schema
-- Database: PostgreSQL (Supabase)

-- Extension untuk pencarian LIKE yang lebih cepat
CREATE EXTENSION IF NOT EXISTS pg_trgm;

-- Tabel: kategori
CREATE TABLE IF NOT EXISTS kategori (
    id_kategori   SERIAL       PRIMARY KEY,
    nama_kategori VARCHAR(100) NOT NULL
);

-- Constraint unique case-insensitive untuk nama_kategori
CREATE UNIQUE INDEX IF NOT EXISTS uq_kategori_nama_lower
    ON kategori (LOWER(nama_kategori));

-- Tabel: kuliner
CREATE TABLE IF NOT EXISTS kuliner (
    id_kuliner   SERIAL  PRIMARY KEY,
    nama_kuliner VARCHAR NOT NULL,
    deskripsi    TEXT    NOT NULL,
    foto         TEXT    NULL,
    id_kategori  INTEGER NOT NULL,
    CONSTRAINT fk_kuliner_kategori FOREIGN KEY (id_kategori)
        REFERENCES kategori (id_kategori)
);

-- Tabel: tempat_kuliner
CREATE TABLE IF NOT EXISTS tempat_kuliner (
    id_tempat  SERIAL        PRIMARY KEY,
    id_kuliner INTEGER       NOT NULL,
    nama_tempat VARCHAR      NOT NULL,
    alamat     TEXT          NOT NULL,
    latitude   NUMERIC(10,7) NULL,
    longitude  NUMERIC(10,7) NULL,
    harga      NUMERIC       NOT NULL CHECK (harga >= 0),
    jam_buka   VARCHAR(10)   NULL,
    jam_tutup  VARCHAR(10)   NULL,
    no_telepon VARCHAR(20)   NULL,
    foto       TEXT          NULL,
    foto_tempat TEXT         NULL,
    CONSTRAINT fk_tempat_kuliner FOREIGN KEY (id_kuliner)
        REFERENCES kuliner (id_kuliner)
);

-- Tabel: users
CREATE TABLE IF NOT EXISTS users (
    id_user    SERIAL       PRIMARY KEY,
    nama       VARCHAR(100) NOT NULL,
    email      VARCHAR      NOT NULL,
    password   VARCHAR      NULL,
    foto_profil TEXT        NULL,
    google_id  VARCHAR      NULL
);

CREATE UNIQUE INDEX IF NOT EXISTS uq_users_email
    ON users (LOWER(email));

-- Tabel: admin
CREATE TABLE IF NOT EXISTS admin (
    id_admin SERIAL  PRIMARY KEY,
    nama     VARCHAR NOT NULL,
    email    VARCHAR NOT NULL,
    password VARCHAR NOT NULL
);

CREATE UNIQUE INDEX IF NOT EXISTS uq_admin_email
    ON admin (LOWER(email));

-- Tabel: ulasan
-- Satu user hanya bisa ulasan satu tempat satu kali
-- rating nullable (bisa hanya komentar tanpa rating, atau sebaliknya)
CREATE TABLE IF NOT EXISTS ulasan (
    id_ulasan INTEGER   GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    id_user   INTEGER   NOT NULL,
    id_tempat INTEGER   NOT NULL,
    rating    INTEGER   NULL CHECK (rating BETWEEN 1 AND 5),
    komentar  TEXT      NULL,
    foto_url  TEXT      NULL,
    tanggal   TIMESTAMP NOT NULL DEFAULT NOW(),
    CONSTRAINT fk_ulasan_user   FOREIGN KEY (id_user)
        REFERENCES users (id_user),
    CONSTRAINT fk_ulasan_tempat FOREIGN KEY (id_tempat)
        REFERENCES tempat_kuliner (id_tempat),
    CONSTRAINT uq_ulasan_user_tempat UNIQUE (id_user, id_tempat)
);

-- Tabel: favorit
-- Satu user hanya bisa favorit satu tempat satu kali
CREATE TABLE IF NOT EXISTS favorit (
    id_favorit        SERIAL    PRIMARY KEY,
    id_user           INTEGER   NOT NULL,
    id_tempat         INTEGER   NOT NULL,
    status_kunjungan  BOOLEAN   NOT NULL DEFAULT FALSE,
    tanggal           TIMESTAMP NOT NULL DEFAULT NOW(),
    CONSTRAINT fk_favorit_user   FOREIGN KEY (id_user)
        REFERENCES users (id_user),
    CONSTRAINT fk_favorit_tempat FOREIGN KEY (id_tempat)
        REFERENCES tempat_kuliner (id_tempat),
    CONSTRAINT uq_favorit_user_tempat UNIQUE (id_user, id_tempat)
);

-- Index untuk performa query

-- Ulasan
CREATE INDEX IF NOT EXISTS idx_ulasan_id_tempat
    ON ulasan (id_tempat);
CREATE INDEX IF NOT EXISTS idx_ulasan_id_user
    ON ulasan (id_user);
CREATE INDEX IF NOT EXISTS idx_ulasan_tempat_rating
    ON ulasan (id_tempat, rating)
    WHERE rating IS NOT NULL;
CREATE INDEX IF NOT EXISTS idx_ulasan_user_tempat
    ON ulasan (id_user, id_tempat);
CREATE INDEX IF NOT EXISTS idx_ulasan_tempat_tanggal
    ON ulasan (id_tempat, tanggal DESC);

-- Favorit
CREATE INDEX IF NOT EXISTS idx_favorit_id_user
    ON favorit (id_user);
CREATE INDEX IF NOT EXISTS idx_favorit_user_tempat
    ON favorit (id_user, id_tempat);

-- Tempat kuliner
CREATE INDEX IF NOT EXISTS idx_tempat_kuliner_id_kuliner
    ON tempat_kuliner (id_kuliner);
CREATE INDEX IF NOT EXISTS idx_tempat_kuliner_koordinat
    ON tempat_kuliner (id_tempat)
    WHERE latitude IS NOT NULL AND longitude IS NOT NULL;

-- Kuliner
CREATE INDEX IF NOT EXISTS idx_kuliner_id_kategori
    ON kuliner (id_kategori);
CREATE INDEX IF NOT EXISTS idx_kuliner_nama_trgm
    ON kuliner USING gin (nama_kuliner gin_trgm_ops);
CREATE INDEX IF NOT EXISTS idx_kuliner_nama_lower
    ON kuliner (LOWER(nama_kuliner));

-- Kategori
CREATE INDEX IF NOT EXISTS idx_kategori_nama_lower
    ON kategori (LOWER(nama_kategori));
CREATE INDEX IF NOT EXISTS idx_kategori_nama_trgm
    ON kategori USING gin (nama_kategori gin_trgm_ops);

-- Users
CREATE INDEX IF NOT EXISTS idx_users_email
    ON users (email);
CREATE INDEX IF NOT EXISTS idx_users_nama_lower
    ON users (LOWER(nama));
CREATE INDEX IF NOT EXISTS idx_users_email_lower
    ON users (LOWER(email));

-- Admin
CREATE INDEX IF NOT EXISTS idx_admin_email
    ON admin (email);

-- =============================================================================
-- Data Awal (Seed Data)
-- Urutan insert sesuai foreign key dependency
-- =============================================================================

-- Reset sequence agar tidak konflik dengan data yang diinsert
SELECT setval('kategori_id_kategori_seq', 100, true);
SELECT setval('kuliner_id_kuliner_seq', 100, true);
SELECT setval('tempat_kuliner_id_tempat_seq', 100, true);
SELECT setval('users_id_user_seq', 200, true);
SELECT setval('admin_id_admin_seq', 10, true);
SELECT setval('favorit_id_favorit_seq', 300, true);

-- 1. Kategori
INSERT INTO public.kategori (id_kategori, nama_kategori) VALUES
    (4, 'Makanan Berat'),
    (5, 'Camilan'),
    (14, 'Minuman')
ON CONFLICT DO NOTHING;

-- 2. Kuliner
INSERT INTO public.kuliner (id_kuliner, id_kategori, nama_kuliner, deskripsi, foto) VALUES
    (22, 4, 'Mie Koclok', 'Mie Koclok adalah kuliner mi khas Cirebon, Jawa Barat, yang disajikan dengan siraman kuah putih kental gurih berbasis kaldu ayam dan santan. Hidangan unik ini menawarkan perpaduan rasa yang kaya dan menghangatkan.', 'https://kppeplufcluygonkolou.supabase.co/storage/v1/object/public/foto-makanan/mie%20koclok%20mas%20edi.webp'),
    (23, 4, 'Nasi Jamblang', 'ds;ksjlnvj', 'https://kppeplufcluygonkolou.supabase.co/storage/v1/object/public/foto-makanan/nasi%20jamblang%20ibu%20nur.webp'),
    (24, 4, 'Docang', 'Docang adalah salah satu makanan tradisional khas Cirebon, Jawa Barat, yang memiliki cita rasa unik, gurih, dan sedikit asam segar. Kuliner ini merupakan salah satu hidangan legendaris yang sarat akan nilai sejarah dan budaya masyarakat.', 'https://kppeplufcluygonkolou.supabase.co/storage/v1/object/public/foto-makanan/docang%20gtc.webp'),
    (25, 4, 'Nasi Lengko', 'Nasi lengko (atau biasa disebut sega lengko) adalah makanan khas masyarakat Pantura (Pantai Utara Jawa), khususnya sangat populer di daerah Cirebon, Indramayu, Brebes, dan Tegal.', 'https://kppeplufcluygonkolou.supabase.co/storage/v1/object/public/foto-makanan/Nasi%20Lengko%20H.%20Barno.jpg'),
    (26, 4, 'Sate Kalong', 'Sate kalong adalah salah satu kuliner legendaris dan ikonik khas Kota Cirebon, Jawa Barat, yang memiliki keunikan mendalam baik dari segi nama, bahan baku, hingga proses pembuatannya.', 'https://kppeplufcluygonkolou.supabase.co/storage/v1/object/public/foto-makanan/Sate%20Kalong%20%28Kerbau%29%20Bpk.%20Karyadi.jpg'),
    (27, 4, 'Bubur Sop Ayam', 'Bubur sop ayam adalah hidangan tradisional Indonesia yang memadukan kelembutan bubur nasi dengan kesegaran kuah sop berkaldu gurih.', 'https://kppeplufcluygonkolou.supabase.co/storage/v1/object/public/foto-makanan/Bubur%20Sop%20Ayam%20M.%20Kapi.jpg'),
    (28, 5, 'Tahu Gejrot', 'Tahu gejrot adalah kuliner tradisional khas Cirebon, Jawa Barat, yang menyajikan perpaduan sempurna antara rasa manis, asam, asin, dan pedas dalam satu piring.', 'https://kppeplufcluygonkolou.supabase.co/storage/v1/object/public/foto-makanan/Tahu%20Gejrot%20Kanoman%20Mang%20Wawan.jpg'),
    (29, 5, 'Kue Tapel', 'Kue tapel merupakan jajanan tradisional khas Cirebon dan Indramayu yang memiliki bentuk menyerupai crepe atau kerak telor versi manis.', 'https://kppeplufcluygonkolou.supabase.co/storage/v1/object/public/foto-makanan/Kue%20Tapel%20Khas%20Cirebon%20Ibu%20Lena.webp'),
    (61, 14, 'Es kopyor', 'bhbskdbjlszbljdnd', null),
    (64, 4, 'Mie Yamin', 'Mie Yamin adalah mi dengan kuah hangat berisi bakso, tahu, dan siomay, dengan topping cacahan daging berbumbu serta pangsit.', 'https://kppeplufcluygonkolou.supabase.co/storage/v1/object/public/foto-makanan/mie-yamin.webp'),
    (65, 4, 'Empal Gentong', 'Empal Gentong adalah hidangan ikonik Cirebon berupa potongan daging dan jeroan sapi dalam kuah santan kuning kaya rempah yang dimasak di dalam gentong tanah liat dengan kayu bakar.', 'https://kppeplufcluygonkolou.supabase.co/storage/v1/object/public/foto-makanan/empal-gentong.webp'),
    (66, 4, 'Gado-gado Cirebon', 'Gado-gado ala Cirebon berisi sayuran segar, kentang, lontong, dan telur rebus yang disiram bumbu kacang halus, lalu ditaburi kerupuk udang dan emping manis.', 'https://kppeplufcluygonkolou.supabase.co/storage/v1/object/public/foto-makanan/gado-gado-cirebon.webp'),
    (67, 4, 'Empal Asem', 'Empal Asem adalah kuliner khas Cirebon berisi irisan daging sapi dalam kuah bening yang segar, asam, dan pedas.', 'https://kppeplufcluygonkolou.supabase.co/storage/v1/object/public/foto-makanan/empal-asem.webp'),
    (68, 14, 'Es Tapai Ketan', 'Es Tapai Ketan adalah minuman tradisional khas Cirebon dari tapai ketan fermentasi yang disajikan dingin dengan es batu dan air daun katuk sebagai pewarna alami.', 'https://kppeplufcluygonkolou.supabase.co/storage/v1/object/public/foto-makanan/es-tapai-ketan.webp'),
    (86, 14, 'Es kopyor 4848', 'minuman segar khas cirebon', null)
ON CONFLICT DO NOTHING;

-- 3. Tempat Kuliner
INSERT INTO public.tempat_kuliner (id_tempat, id_kuliner, nama_tempat, alamat, latitude, longitude, jam_buka, jam_tutup, foto_tempat, harga, foto, no_telepon) VALUES
    (10, 22, 'Mie Koclok pak selamet baru udin', 'Jl. Lawanggada, Pekalipan, Kota Cirebon', '-6.7249022', '108.5627866', null, null, 'https://kppeplufcluygonkolou.supabase.co/storage/v1/object/public/foto-tempat-kuliner/mie%20koclok%20mas%20edi.webp', '15000.00', 'https://kppeplufcluygonkolou.supabase.co/storage/v1/object/public/foto-ulasan/kuliner/1795422867974_a6es8r216mm.jpg', null),
    (11, 23, 'Nasi Jamblang baru', 'Jl. Cangkring II No. 45, Kejaksan, Kota Cirebon', '-6.7151977', '108.5547014', '07:00:00', '21:00:00', 'https://kppeplufcluygonkolou.supabase.co/storage/v1/object/public/foto-tempat-kuliner/nasi%20jamblang%20ibu%20nur.jpg', '15000.00', 'https://kppeplufcluygonkolou.supabase.co/storage/v1/object/public/foto-makanan/nasi%20jamblang%20ibu%20nur.webp', '085101785888'),
    (12, 24, 'Docang Pak Kumis Khas Cirebon', '7HM3+WMQ, Jl. Tentara Pelajar, Pekiringan, Kec. Kesambi, Kota Cirebon, Jawa Barat 45131', '-6.7151658', '108.5542188', '06:00:00', '20:00:00', 'https://kppeplufcluygonkolou.supabase.co/storage/v1/object/public/foto-tempat-kuliner/docang%20pa%20kumis.webp', '9000.00', 'https://kppeplufcluygonkolou.supabase.co/storage/v1/object/public/foto-makanan/docang%20pa%20kumis.jpg', '085295614194'),
    (13, 25, 'Nasi Lengko H. Barno', 'Jl. Pagongan No.15B, Pekalangan, Kec. Kejaksan, Kota Cirebon, Jawa Barat 45123', '-6.7160903', '108.5607908', '07:00:00', '21:00:00', 'https://kppeplufcluygonkolou.supabase.co/storage/v1/object/public/foto-tempat-kuliner/Nasi%20Lengko%20H.%20Barno.jpg', '25000.00', 'https://kppeplufcluygonkolou.supabase.co/storage/v1/object/public/foto-makanan/Nasi%20Lengko%20H.%20Barno.jpg', '085833510582'),
    (14, 26, 'Sate Kalong (Kerbau) Bpk. Karyadi', 'Jl. Lemahwungkuk No.68, Lemahwungkuk, Kec. Lemahwungkuk, Kota Cirebon, Jawa Barat 45111', '-6.7199275', '108.5683480', '16:00:00', '22:00:00', 'https://kppeplufcluygonkolou.supabase.co/storage/v1/object/public/foto-tempat-kuliner/Sate%20Kalong%20%28Kerbau%29%20Bpk.%20Karyadi.webp', '25000.00', 'https://kppeplufcluygonkolou.supabase.co/storage/v1/object/public/foto-makanan/Sate%20Kalong%20%28Kerbau%29%20Bpk.%20Karyadi.jpg', '083894935864'),
    (15, 27, 'Bubur Sop Ayam M. Kapi', 'Jl. Tentara Pelajar No. 56, Kejaksan, Kota Cirebon', '-6.7153095', '108.5551511', '06:00:00', '12:00:00', 'https://kppeplufcluygonkolou.supabase.co/storage/v1/object/public/foto-tempat-kuliner/Bubur%20Sop%20Ayam%20M.%20Kapi.jpg', '15000.00', 'https://kppeplufcluygonkolou.supabase.co/storage/v1/object/public/foto-makanan/Bubur%20Sop%20Ayam%20M.%20Kapi.jpg', '085315022700'),
    (16, 28, 'Tahu Gejrot Kanoman Mang Wawan', 'Jl. Lemahwungkuk No.37, Lemahwungkuk, Kec. Lemahwungkuk, Kota Cirebon, Jawa Barat 45111', '-6.7204652', '108.5685924', '07:30:00', '17:00:00', 'https://kppeplufcluygonkolou.supabase.co/storage/v1/object/public/foto-tempat-kuliner/Tahu%20Gejrot%20Kanoman%20Mang%20Wawan.jpg', '10000.00', 'https://kppeplufcluygonkolou.supabase.co/storage/v1/object/public/foto-makanan/Tahu%20Gejrot%20Kanoman%20Mang%20Wawan.jpg', '085195004475'),
    (17, 29, 'Kue Tapel', 'Gg. Alas Demang 1, Pekalangan, Kec. Pekalipan, Kota Cirebon, Jawa Barat 45118', '-6.7162115', '108.5602673', null, null, 'https://kppeplufcluygonkolou.supabase.co/storage/v1/object/public/foto-tempat-kuliner/Kue%20Tapel%20Khas%20Cirebon%20Ibu%20Lena.jpg', '7500.00', 'https://kppeplufcluygonkolou.supabase.co/storage/v1/object/public/foto-makanan/Kue%20Tapel%20Khas%20Cirebon%20Ibu%20Lena.webp', '089667760070'),
    (21, 23, 'Nasi Jamblang Mang Dul', 'Jl. DR. Cipto Mangunkusumo No.8, Pekiringan, Kec. Kesambi, Kota Cirebon, Jawa Barat 45131', '-6.7124565', '108.5506802', '05:00:00', '00:00:00', 'https://kppeplufcluygonkolou.supabase.co/storage/v1/object/public/foto-tempat-kuliner/nasi%20jamblang%20mang%20dul.webp', '25000.00', 'https://kppeplufcluygonkolou.supabase.co/storage/v1/object/public/foto-makanan/nasi%20jamblang%20mang%20dul.webp', '(0231)206564'),
    (36, 61, 'Es kopyor baru enak', 'Jl. Karanggetas No.9, Pekalangan, Kec. Pekalipan, Kota Cirebon, Jawa Barat 45118', '-6.7063000', '108.5570000', null, null, null, '15000.00', 'https://kppeplufcluygonkolou.supabase.co/storage/v1/object/public/foto-tempat-kuliner/kuliner/c0c9f89d-6161-42d6-b9bd-78121aecaac7.jpg', '08963244242'),
    (39, 64, 'Mie Yamin', 'Jl. Kebon Cai, Pekalangan, Kec. Pekalipan, Kota Cirebon', '-6.7165000', '108.5595000', '09:00:00', '18:00:00', 'https://kppeplufcluygonkolou.supabase.co/storage/v1/object/public/foto-tempat-kuliner/mie-yamin-mas-bewok.webp', '15000.00', 'https://kppeplufcluygonkolou.supabase.co/storage/v1/object/public/foto-ulasan/kuliner/1795419424134_ecyv1nca3r8.webp', null),
    (40, 65, 'Empal Gentong', 'Jl. Pramuka (samping Kantor Kecamatan Harjamukti), Kalijaga, Kec. Harjamukti, Kota Cirebon', '-6.7520000', '108.5390000', '09:00:00', '14:00:00', 'https://kppeplufcluygonkolou.supabase.co/storage/v1/object/public/foto-tempat-kuliner/empal-gentong-mang-edi.webp', '17000.00', 'https://kppeplufcluygonkolou.supabase.co/storage/v1/object/public/foto-ulasan/kuliner/1795419632557_sqc7vxy5l5e.jpg', null),
    (41, 65, 'Empal Gentong', 'Jl. Majasem (samping SPBU), Kec. Kesambi, Kota Cirebon', '-6.7290000', '108.5430000', '08:00:00', '16:00:00', 'https://kppeplufcluygonkolou.supabase.co/storage/v1/object/public/foto-tempat-kuliner/empal-gentong-mang-ben.webp', '18000.00', 'https://kppeplufcluygonkolou.supabase.co/storage/v1/object/public/foto-ulasan/kuliner/1795419983564_60vb2dbdj8i.jpg', null),
    (42, 65, 'Empal Gentong Krucuk', 'Jl. Slamet Riyadi (samping Bank BTN Krucuk), Kesenden, Kec. Kejaksan, Kota Cirebon', '-6.7196000', '108.5567000', '06:30:00', '21:30:00', 'https://kppeplufcluygonkolou.supabase.co/storage/v1/object/public/foto-tempat-kuliner/empal-gentong-krucuk.webp', '22000.00', 'https://kppeplufcluygonkolou.supabase.co/storage/v1/object/public/foto-ulasan/kuliner/1795420106178_8nrdlcj12kn.jpg', null),
    (43, 65, 'Empal Gentong krucuk 1', 'Jl. Slamet Riyadi No. 1, Kesenden, Kec. Kejaksan, Kota Cirebon', '-6.7189000', '108.5561000', '07:00:00', '17:00:00', 'https://kppeplufcluygonkolou.supabase.co/storage/v1/object/public/foto-tempat-kuliner/empal-gentong-mang-darma.webp', '23000.00', 'https://kppeplufcluygonkolou.supabase.co/storage/v1/object/public/foto-ulasan/kuliner/1795421221061_sxp42lkc8o.jpg', '089655077400'),
    (44, 66, 'Gado-gado Cirebon', 'Jl. Kasepuhan (samping Masjid Sang Cipta Rasa), Kec. Lemahwungkuk, Kota Cirebon', '-6.7256000', '108.5678000', '07:00:00', '20:00:00', 'https://kppeplufcluygonkolou.supabase.co/storage/v1/object/public/foto-tempat-kuliner/gado-gado-ibu-ipeh-kasepuhan.webp', '18000.00', 'https://kppeplufcluygonkolou.supabase.co/storage/v1/object/public/foto-ulasan/kuliner/1795421044168_x3xmzcy7kp.png', null),
    (45, 67, 'Empal Asem', 'Jl. Slamet Riyadi (samping Bank BTN Krucuk), Kesenden, Kec. Kejaksan, Kota Cirebon', '-6.7196000', '108.5567000', '06:30:00', '21:30:00', 'https://kppeplufcluygonkolou.supabase.co/storage/v1/object/public/foto-tempat-kuliner/empal-asem-krucuk.webp', '22000.00', 'https://kppeplufcluygonkolou.supabase.co/storage/v1/object/public/foto-ulasan/kuliner/1795421270710_yu5024cdydk.webp', null),
    (46, 67, 'Empal Asem', 'Jl. Pangeran Diponegoro No. 23, Kesenden, Kec. Kejaksan, Kota Cirebon', '-6.7168000', '108.5578000', '07:00:00', '17:00:00', 'https://kppeplufcluygonkolou.supabase.co/storage/v1/object/public/foto-tempat-kuliner/empal-asem-mang-darma-2.webp', '23000.00', 'https://kppeplufcluygonkolou.supabase.co/storage/v1/object/public/foto-ulasan/kuliner/1795420775789_xrvu5w8f69a.jpg', '081281138556'),
    (47, 68, 'Es Tapai Ketan', 'Pertigaan Jl. Kartini dan Jl. KS Tubun, Kec. Kejaksan, Kota Cirebon', '-6.7125000', '108.5570000', '09:00:00', '21:00:00', 'https://kppeplufcluygonkolou.supabase.co/storage/v1/object/public/foto-tempat-kuliner/es-tapai-ketan-mang-mur.webp', '5000.00', 'https://kppeplufcluygonkolou.supabase.co/storage/v1/object/public/foto-ulasan/kuliner/1795422794249_ch9y1c2p8m.jpg', null),
    (48, 26, 'Sate Kalong M. Joni', 'Kesambi Dalam, Kec. Kesambi, Kota Cirebon', '-6.7190000', '108.5520000', '17:00:00', '23:00:00', 'https://kppeplufcluygonkolou.supabase.co/storage/v1/object/public/foto-tempat-kuliner/sate-kalong-m-joni.webp', '25000.00', 'https://kppeplufcluygonkolou.supabase.co/storage/v1/object/public/foto-makanan/Sate%20Kalong%20%28Kerbau%29%20Bpk.%20Karyadi.jpg', null),
    (50, 23, 'Nasi Jamblang', 'Jl. Yos Sudarso No. 1, Panjunan, Kec. Lemahwungkuk, Kota Cirebon', '-6.7060000', '108.5688000', '06:00:00', '16:00:00', 'https://kppeplufcluygonkolou.supabase.co/storage/v1/object/public/foto-tempat-kuliner/nasi-jamblang-pelabuhan-hj-sumarni.webp', '25000.00', 'https://kppeplufcluygonkolou.supabase.co/storage/v1/object/public/foto-ulasan/kuliner/1795422634098_78p6wwoxd1u.webp', null),
    (51, 27, 'Bubur M. Toha', 'Jl. Moh. Toha, Kota Cirebon', '-6.7135000', '108.5565000', '00:00:00', '23:59:00', 'https://kppeplufcluygonkolou.supabase.co/storage/v1/object/public/foto-tempat-kuliner/bubur-m-toha.webp', '15000.00', 'https://kppeplufcluygonkolou.supabase.co/storage/v1/object/public/foto-makanan/Bubur%20Sop%20Ayam%20M.%20Kapi.jpg', null),
    (52, 29, 'Kue Tapel', 'Pasar Kanoman, Kec. Lemahwungkuk, Kota Cirebon', '-6.7215000', '108.5688000', '06:00:00', '17:00:00', 'https://kppeplufcluygonkolou.supabase.co/storage/v1/object/public/foto-tempat-kuliner/kue-tapel-pasar-kanoman.webp', '7500.00', 'https://kppeplufcluygonkolou.supabase.co/storage/v1/object/public/foto-ulasan/kuliner/1795422397397_79j99jy9p05.jpg', null),
    (53, 28, 'Tahu Gejrot', 'Pertigaan Pecinan, Pasar Kanoman, Kec. Lemahwungkuk, Kota Cirebon', '-6.7208000', '108.5689000', '08:00:00', '17:00:00', 'https://kppeplufcluygonkolou.supabase.co/storage/v1/object/public/foto-tempat-kuliner/tahu-gejrot-mang-wardi.webp', '10000.00', 'https://kppeplufcluygonkolou.supabase.co/storage/v1/object/public/foto-ulasan/kuliner/1795422043310_vvmy8j8czz.jpg', null),
    (55, 22, 'Mie Koclok mas rizki', 'Jl. Pekalipan No. 99, Kec. Pekalipan, Kota Cirebon', '-6.7240000', '108.5640000', '16:00:00', '22:00:00', 'https://kppeplufcluygonkolou.supabase.co/storage/v1/object/public/foto-tempat-kuliner/mie-koclok-abah-gaul.webp', '15000.00', 'https://kppeplufcluygonkolou.supabase.co/storage/v1/object/public/foto-ulasan/kuliner/1795421329177_a97zgg3rytu.webp', null),
    (56, 25, 'Nasi Lengko Ibu Tino', 'Jl. Nyi Mas Gandasari, Pekalangan, Kec. Pekalipan, Kota Cirebon', '-6.7175000', '108.5615000', '09:00:00', '15:00:00', 'https://kppeplufcluygonkolou.supabase.co/storage/v1/object/public/foto-tempat-kuliner/nasi-lengko-ibu-tino.webp', '11000.00', 'https://kppeplufcluygonkolou.supabase.co/storage/v1/object/public/foto-makanan/Nasi%20Lengko%20H.%20Barno.jpg', null),
    (57, 24, 'Docang', 'Jl. Nyi Mas Gandasari, Pekalangan, Kec. Pekalipan, Kota Cirebon', '-6.7170000', '108.5610000', null, null, 'https://kppeplufcluygonkolou.supabase.co/storage/v1/object/public/foto-tempat-kuliner/docang-ibu-tino.webp', '10000.00', 'https://kppeplufcluygonkolou.supabase.co/storage/v1/object/public/foto-ulasan/kuliner/1795419669051_vof1uqr08k.webp', null),
    (72, 86, 'Es kopyor 4848 baru', 'Jl.karangjaya, Kec astanajapura, Cirebon', '-6.7134641', '108.5623958', null, null, null, '40000.00', 'https://kppeplufcluygonkolou.supabase.co/storage/v1/object/public/foto-tempat-kuliner/kuliner/f084ddb7-ef73-4c07-9377-996cd63019f3.jpg', null)
ON CONFLICT DO NOTHING;

-- 4. Admin
INSERT INTO public.admin (id_admin, nama, email, password) VALUES
    (1, 'Admin Mangan Yukkk', 'admin@gmail.com', '$2y$10$CJnm0y6hGJkAw1QBKJcQbOYsI9IxtbIbkMxYDOAvvoazHwT5c/TOm')
ON CONFLICT DO NOTHING;

-- 5. Users (password di-hash dengan bcrypt, data asli dari produksi)
INSERT INTO public.users (id_user, google_id, nama, email, foto_profil, password) VALUES
    (2, '107199244633774589805', 'Rizki aidil Fazri', 'rizkiaidilfazri@gmail.com', 'https://kppeplufcluygonkolou.supabase.co/storage/v1/object/public/foto-profile/profil/2/3c4e4626-844d-4b1c-80e1-817ee0006279.jpg', null),
    (5, null, 'RIZKI AIDIL FAZRI', 'rizkiaidilfazri1@gmail.com', null, '$2y$10$kbRr.DqgAJk62Zuc/uwsKepADIDMekSiThN0zAc2eTSDVBNOBGl3C'),
    (6, null, 'hilal', 'hilal@gmail.com', 'https://kppeplufcluygonkolou.supabase.co/storage/v1/object/public/foto-profile/profil/6/b982083f-a678-4f19-9c17-7db92860f494.jpg', '$2y$10$9xsBeY/c/UYPDT4demk/r.WuVuCaXrm45ONrPEUFafM2CQSb8eH3a'),
    (13, '103176405997652349525', 'Ibrahim Hilal', 'ibrahimhilal477@gmail.com', 'https://lh3.googleusercontent.com/a/ACg8ocKd5gRWFK0kbH0-kObgkU0LLFcBW5y8J5iT2bISIEyWkDEL77jL=s96-c', '$2y$10$k3LyPFatMecafDVx4QrfmevPuQmrkeJcpOyuRLbBuiNyBya9gKvva'),
    (21, null, 'Rizki', 'rizki@gmail.com', 'https://kppeplufcluygonkolou.supabase.co/storage/v1/object/public/foto-profile/profil/21/14af545d-26c3-429b-8a0f-7413fafdd551.jpg', '$2y$10$MoqgMdKHXh2bibNsJDD8ze8UB0Ip5fCNMhN59sMchvnw.BdhuoLN2'),
    (26, '111455307520058583782', 'euis fahiraa.y', 'euisfahiraa.y@gmail.com', 'https://lh3.googleusercontent.com/a/ACg8ocIH6Ta6EO2ukMpmWuPVzgrRmqKaq9_YMqkVNdujlYT7yFvUQ7Q=s96-c', null),
    (39, null, 'mings', 'mingyu21@gmail.com', 'https://kppeplufcluygonkolou.supabase.co/storage/v1/object/public/foto-profile/profil/39/8b166aa1-ed26-4bab-96f1-876b4d8816ba.jpg', '$2y$10$ObEMV6HFUg.hyHNiFKrXHOZ0DFucHb/UR1xA89x04Ryq/ApYrVnAq'),
    (42, null, 'eyis', 'adefya@gmail.com', 'https://kppeplufcluygonkolou.supabase.co/storage/v1/object/public/foto-profile/profil/42/14f74721-ff0f-4b91-a29b-d86b43114538.jpg', '$2y$10$pnCPcgdqRmiapcbufIo3Se4Q9z8J8t/Z4kU0R59SzqB8LCxV2imlK'),
    (97, '117859014587435234566', 'Adam Fadli', 'adamfadli997@gmail.com', 'https://kppeplufcluygonkolou.supabase.co/storage/v1/object/public/foto-profile/profil/97/4e6a50cb-1ef1-4a67-a599-997aad37f39b.jpg', null),
    (100, null, 'Kiki', 'itagura.ki@gmail.com', null, '$2y$10$8c8c0M1rtVoMchpSaktT6O.qnyqCMGV6YNDayXezK95xO9R8nWnEm'),
    (105, '112859875942354806240', 'Madina', 'madinatulzahra03@gmail.com', 'https://lh3.googleusercontent.com/a/ACg8ocKuaVHmr1mDCfF7_iWa6BEcrQZuRO8ne6T461E5tDkSl8nZiobSvg=s96-c', null),
    (107, null, 'arbe', 'ayusinr@gmail.com', null, '$2y$10$DrdgA1BezkMyZXJ.WuqtSO/7Z4n9dGMzZ4OCADqIepo6oKd9kiBti'),
    (120, '113233516287385655454', 'fariz rachmann', 'siapaja133@gmail.com', 'https://lh3.googleusercontent.com/a/ACg8ocKrrhaDQtFYVlkG2_6kP-LBuKdk5M-Lc9fEtJ0Jifq7Fgipqg=s96-c', null)
ON CONFLICT DO NOTHING;

-- 6. Ulasan (data sample dari produksi)
INSERT INTO public.ulasan (id_ulasan, id_user, id_tempat, rating, komentar, tanggal, foto_url) VALUES
    (13, 66, 10, 4, null, '2026-10-30 08:01:59.786311', null),
    (34, 21, 10, 5, '****** banget ***', '2026-11-02 15:12:32.066479', null),
    (40, 6, 17, 5, 'enak sekali', '2026-11-02 15:33:59.920373', null),
    (41, 18, 17, 4, 'lumayan enak', '2026-11-02 15:35:12.201381', null),
    (42, 2, 17, 3, 'ok aja', '2026-11-02 15:35:53.38708', null),
    (57, 100, 10, 4, 'Enak rasane', '2026-11-03 10:12:57.011281', null),
    (61, 105, 10, 5, 'mantapp', '2026-11-03 15:58:05.742479', null),
    (74, 97, 16, 4, 'baikkkk', '2026-11-04 03:43:57.396522', null),
    (82, 107, 10, 5, null, '2026-11-04 12:21:02.685824', null),
    (105, 2, 10, 5, 'mantapp enak sekali', '2026-11-16 08:19:51.679811', null),
    (106, 42, 11, 5, 'sedappppppppppppppp', '2026-11-18 07:28:39.981725', null),
    (107, 42, 12, 4, 'enakbangetbrayyyyyyyy', '2026-11-18 07:29:11.021378', null),
    (108, 42, 13, 4, 'lumayan enak', '2026-11-18 07:29:50.048157', null),
    (109, 42, 14, 5, 'rasanya ngalong bgt', '2026-11-18 07:30:17.089496', null),
    (110, 42, 21, 2, 'b aja', '2026-11-18 07:31:13.00346', null),
    (162, 97, 10, 4, 'mantap', '2026-11-30 23:50:46.824865', null)
ON CONFLICT DO NOTHING;

-- 7. Favorit (data sample dari produksi)
INSERT INTO public.favorit (id_favorit, id_user, id_tempat, status_kunjungan, tanggal) VALUES
    (49, 18, 13, false, '2026-10-28 18:51:27.459686'),
    (66, 42, 21, false, '2026-10-29 07:47:13.400713'),
    (98, 21, 11, false, '2026-11-02 11:05:29.54646'),
    (100, 2, 21, false, '2026-11-02 13:32:04.450454'),
    (109, 100, 11, false, '2026-11-03 03:37:33.791253'),
    (111, 100, 10, false, '2026-11-03 09:55:00.452133'),
    (119, 39, 10, false, '2026-11-04 19:02:57.367808'),
    (124, 39, 14, false, '2026-11-19 14:07:33.190789'),
    (136, 39, 44, false, '2026-11-19 17:30:29.792497'),
    (189, 97, 10, false, '2026-11-30 23:50:00.808406'),
    (192, 120, 10, false, '2026-12-01 05:24:28.78417')
ON CONFLICT DO NOTHING;
