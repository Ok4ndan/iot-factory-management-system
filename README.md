# IoT Factory Management System

Web tabanlı IoT Fabrika Yönetim ve İzleme Sistemi. Proje; fabrika, üretim hattı, makine ve sensör bilgilerinin SQL Server üzerinde yönetilmesini ve web panelinden izlenmesini amaçlar.

## Özellikler

- Dashboard üzerinde fabrika, makine, sensör ve alarm özetleri
- Makine listesi ve makine durumlarının görüntülenmesi
- Son sensör ölçümlerinin tablo ve grafik olarak gösterilmesi
- Sensör seçerek geçmiş ölçümlerin tarih aralığına göre incelenmesi
- Açık ve görülmüş alarmların listelenmesi
- SQL Server bağlantı sağlık kontrolü

## Teknolojiler

- Backend: Python, FastAPI, SQLAlchemy, pyodbc
- Frontend: HTML, CSS, JavaScript, Chart.js
- Veritabanı: Microsoft SQL Server (MSSQLLocalDB ile geliştirilmiştir)
- Sürüm kontrolü: Git ve GitHub

## Proje yapısı

```text
.
├── backend/
│   ├── main.py
│   ├── database.py
│   ├── requirements.txt
│   └── routers/
│       ├── dashboard.py
│       └── sensors.py
├── frontend/
│   ├── index.html
│   ├── css/style.css
│   └── js/app.js
├── database/
│   └── SQL kurulum, veri ekleme ve view betikleri
├── docs/reports/
├── data/                 # Yerel veri setleri; Git tarafından izlenmez
└── README.md
```

## Kurulum

### Gereksinimler

- Python 3.12 veya uyumlu bir Python sürümü
- Microsoft SQL Server / MSSQLLocalDB
- Windows üzerinde Microsoft ODBC Driver 18 for SQL Server

### Veritabanı

`database/` klasöründeki SQL betiklerini proje veritabanına uygulayın. Backend ayarları şu an geliştirme ortamındaki yerel bağlantıyı kullanır:

- Sunucu: `(localdb)\MSSQLLocalDB`
- Veritabanı: `IoTFactoryManagement_v2`
- Kimlik doğrulama: Windows Authentication

Farklı bir SQL Server kullanıyorsanız `backend/database.py` içindeki `SERVER` ve `DATABASE` değerlerini kendi ortamınıza göre düzenleyin. Gerçek kullanıcı adı/parola veya gizli bağlantı bilgilerini Git'e eklemeyin.

### Backend

Proje kök dizininde:

```powershell
cd backend
py -3.12 -m venv .venv
.venv\Scripts\Activate.ps1
pip install -r requirements.txt
uvicorn main:app --reload
```

API dokümantasyonu: `http://127.0.0.1:8000/docs`

Sağlık kontrolü: `http://127.0.0.1:8000/api/health`

### Frontend

Yeni bir PowerShell penceresinde proje kök dizininden:

```powershell
cd frontend
python -m http.server 5500
```

Arayüz: `http://127.0.0.1:5500`

## Veri setleri

Büyük veri setleri `data/` altında yerel olarak tutulur ve `.gitignore` nedeniyle GitHub'a gönderilmez. Projeyi klonlayan kişiler veri setlerini ayrıca edinmelidir.
