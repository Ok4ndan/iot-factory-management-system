
from fastapi import FastAPI, HTTPException
from fastapi.middleware.cors import CORSMiddleware
from database import test_connection
from routers import dashboard, sensors
app = FastAPI(
    title="IoT Factory Management API",
    description="Fabrika yönetim ve izleme sistemi API",
    version="1.0.0"
)
app.add_middleware(
    CORSMiddleware,
    allow_origins=[
        "http://127.0.0.1:5500",
        "http://localhost:5500"
    ],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"]
)
app.include_router(dashboard.router)
app.include_router(sensors.router)


@app.get("/")
def home():
    return {
        "message": "IoT Factory Management API çalışıyor!"
    }


@app.get("/api/health")
def health():
    try:
        database_name = test_connection()

        return {
            "status": "healthy",
            "database": "connected",
            "database_name": database_name
        }

    except Exception as error:
        raise HTTPException(
            status_code=500,
            detail=f"Veritabanı bağlantı hatası: {str(error)}"
        )
