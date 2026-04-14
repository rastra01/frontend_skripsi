# PANDUAN DEPLOYMENT DAN TESTING SISTEM 65 RUMAH

## 🏗️ BACKEND LARAVEL DEPLOYMENT

### 1. Copy Files ke Laravel Project

```bash
# Copy migration file
cp LARAVEL_MIGRATION_rumah.php /path/to/laravel/database/migrations/2024_01_15_create_rumah_table.php

# Copy model
cp LARAVEL_MODEL_Rumah.php /path/to/laravel/app/Models/Rumah.php

# Copy controller
cp LARAVEL_CONTROLLER_RumahController.php /path/to/laravel/app/Http/Controllers/RumahController.php
```

### 2. Update routes/api.php

```php
// Tambahkan di routes/api.php
use App\Http\Controllers\RumahController;

Route::prefix('rumah')->group(function () {
    Route::get('/', [RumahController::class, 'index']);
    Route::get('/kosong', [RumahController::class, 'rumahKosong']);
    Route::get('/{kode}', [RumahController::class, 'show']);
    Route::put('/{kode}/ganti-pemilik', [RumahController::class, 'gantiPemilik']);
    Route::put('/{kode}/kosongkan', [RumahController::class, 'kosongkan']);
    Route::post('/seed', [RumahController::class, 'seedRumah']);
});

Route::get('/warga/tanpa-rumah', [RumahController::class, 'wargaTanpaRumah']);
```

### 3. Database Migration

```bash
# Jalankan migration
php artisan migrate

# Seed 65 rumah (A1-A20, B1-B20, C1-C25)
curl -X POST http://localhost:8000/api/rumah/seed \
  -H "Content-Type: application/json" \
  -H "Accept: application/json"
```

## 📱 FLUTTER CONFIGURATION

### 1. Update pubspec.yaml dependencies

```yaml
dependencies:
  flutter:
    sdk: flutter
  http: ^1.1.0  # Pastikan ada untuk API calls
```

### 2. Update base URL di rumah_api_service.dart

```dart
// Update baseUrl sesuai server Laravel Anda
static const String baseUrl = 'http://YOUR_LARAVEL_SERVER/api';

// Contoh:
// static const String baseUrl = 'http://localhost:8000/api';
// static const String baseUrl = 'https://your-domain.com/api';
```

### 3. Add ManajemenRumahPage ke Navigation

```dart
// Tambahkan ke main navigation atau admin menu
ListTile(
  leading: Icon(Icons.apartment),
  title: Text('Manajemen 65 Rumah'),
  onTap: () {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => ManajemenRumahPage()),
    );
  },
),
```

## 🧪 TESTING CHECKLIST

### ✅ Backend API Testing

1. **Seed 65 Rumah**
```bash
curl -X POST http://localhost:8000/api/rumah/seed
# Expected: {"success": true, "message": "65 rumah berhasil dibuat"}
```

2. **Get All Rumah**
```bash
curl http://localhost:8000/api/rumah
# Expected: 65 rumah (A1-A20, B1-B20, C1-C25) semua status "kosong"
```

3. **Get Rumah Kosong**
```bash
curl http://localhost:8000/api/rumah/kosong
# Expected: 65 rumah kosong
```

4. **Test Transfer Kepemilikan: Ahmad C5 → Soleh C5**

Step 1: Daftar user Ahmad
```bash
curl -X POST http://localhost:8000/api/register \
  -H "Content-Type: application/json" \
  -d '{
    "username": "ahmad_c5",
    "email": "ahmad@example.com", 
    "password": "password123",
    "nama": "Ahmad",
    "telepon": "081234567890",
    "alamat": "Rumah C5"
  }'
```

Step 2: Assign Ahmad ke C5
```bash
curl -X PUT http://localhost:8000/api/rumah/C5/ganti-pemilik \
  -H "Content-Type: application/json" \
  -d '{"user_id_baru": 1}'  # user_id Ahmad
```

Step 3: Daftar user Soleh  
```bash
curl -X POST http://localhost:8000/api/register \
  -H "Content-Type: application/json" \
  -d '{
    "username": "soleh_c5",
    "email": "soleh@example.com",
    "password": "password123", 
    "nama": "Soleh",
    "telepon": "081234567891",
    "alamat": "Menunggu rumah"
  }'
```

Step 4: Transfer C5: Ahmad → Soleh
```bash
curl -X PUT http://localhost:8000/api/rumah/C5/ganti-pemilik \
  -H "Content-Type: application/json" \
  -d '{"user_id_baru": 2}'  # user_id Soleh
```

5. **Verify Transfer Result**
```bash
curl http://localhost:8000/api/rumah/C5
# Expected: rumah C5 sekarang milik Soleh, Ahmad tidak dihapus dari database
```

### ✅ Flutter UI Testing

1. **Register Page**
   - Buka register page
   - Pastikan dropdown rumah muncul dengan 65 pilihan
   - Pilih salah satu rumah (misal A1)
   - Isi data lengkap dan submit
   - Verifikasi registrasi berhasil

2. **ManajemenRumahPage**
   - Buka halaman Manajemen 65 Rumah
   - Pastikan summary menampilkan: Total 65, Berpenghuni/Kosong count
   - Verifikasi grid 65 rumah per blok (A: 20, B: 20, C: 25)
   - Test klik rumah untuk melihat detail
   - Test transfer kepemilikan via UI
   - Test kosongkan rumah via UI

3. **API Service Integration**
   - Test getAllRumah() method
   - Test gantiPemilikRumah() method  
   - Test kosongkanRumah() method
   - Test getRumahKosong() method

## 🔧 TROUBLESHOOTING

### Database Issues
```sql
-- Cek jumlah rumah
SELECT COUNT(*) FROM rumah; -- Should be 65

-- Cek distribusi per blok
SELECT blok, COUNT(*) as total FROM rumah GROUP BY blok;
-- Expected: A=20, B=20, C=25

-- Cek foreign key constraints
SELECT * FROM information_schema.KEY_COLUMN_USAGE 
WHERE TABLE_NAME = 'rumah' AND CONSTRAINT_NAME LIKE '%foreign%';
```

### Flutter Network Issues
- Pastikan ngrok atau server Laravel running
- Update baseUrl di RumahApiService
- Cek network permissions di Android/iOS
- Test API endpoints manual dengan Postman/curl

### Common Errors
- **Migration failed**: Pastikan users table ada dulu
- **Foreign key error**: Cek kolom user_id di users table
- **Dropdown kosong**: Cek koneksi API dan baseUrl
- **Transfer gagal**: Verifikasi user_id exists di database

## 📈 MONITORING

### Key Metrics
- Total rumah harus selalu 65 (tidak pernah berubah)
- Status hunian: berpenghuni + kosong = 65
- Foreign key integrity: setiap rumah.user_id harus valid atau NULL
- Transfer history: log setiap perubahan kepemilikan

### Database Queries for Monitoring
```sql
-- Cek konsistensi 65 rumah
SELECT 
  COUNT(*) as total_rumah,
  SUM(CASE WHEN status_hunian = 'berpenghuni' THEN 1 ELSE 0 END) as berpenghuni,
  SUM(CASE WHEN status_hunian = 'kosong' THEN 1 ELSE 0 END) as kosong
FROM rumah;

-- Cek warga tanpa rumah
SELECT COUNT(*) as warga_tanpa_rumah 
FROM users u 
LEFT JOIN rumah r ON u.user_id = r.user_id 
WHERE r.user_id IS NULL;

-- Cek duplikasi kepemilikan (should be 0)
SELECT user_id, COUNT(*) as jumlah_rumah 
FROM rumah 
WHERE user_id IS NOT NULL 
GROUP BY user_id 
HAVING COUNT(*) > 1;
```

## 🎯 SUCCESS CRITERIA

✅ **Sistem 65 Rumah Fixed**
- Database memiliki exactly 65 rumah (A1-A20, B1-B20, C1-C25)
- Tidak ada penambahan/pengurangan rumah
- UI menampilkan grid visual 65 rumah

✅ **Transfer Kepemilikan**  
- Ahmad C5 → Soleh C5 berhasil tanpa delete user
- Foreign key relationships intact
- History transfer tercatat

✅ **Registration Integration**
- User baru pilih dari dropdown rumah kosong
- Tidak ada input alamat manual
- Rumah terpilih otomatis assign ke user

✅ **Admin Management**
- Visual grid management 65 rumah
- Transfer kepemilikan via UI
- Monitoring occupancy real-time

**Status: READY FOR DEPLOYMENT & TESTING** ✨