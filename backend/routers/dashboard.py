
from fastapi import APIRouter, Depends
from sqlalchemy.orm import Session
from sqlalchemy import text

from database import get_db

router = APIRouter(
    prefix="/api/dashboard",
    tags=["Dashboard"]
)


@router.get("/summary")
def get_dashboard_summary(db: Session = Depends(get_db)):
    query = text("""
        SELECT
            (SELECT COUNT(DISTINCT FabrikaID)
             FROM vw_Hiyerarsi) AS FabrikaSayisi,

            (SELECT COUNT(DISTINCT MakineID)
             FROM vw_MakineOzeti) AS MakineSayisi,

            (SELECT COUNT(DISTINCT SensorID)
             FROM vw_Hiyerarsi
             WHERE SensorID IS NOT NULL) AS SensorSayisi,

            (SELECT COUNT(*)
             FROM vw_AcikAlarmlar
             WHERE Durum = N'Açık') AS AcikAlarmSayisi,

            (SELECT COUNT(*)
             FROM vw_AcikAlarmlar
             WHERE Durum = N'Görüldü') AS GorulmusAlarmSayisi
    """)

    result = db.execute(query).mappings().first()
    return dict(result)


@router.get("/machines")
def get_machine_summary(db: Session = Depends(get_db)):
    query = text("""
        SELECT *
        FROM vw_MakineOzeti
        ORDER BY MakineKodu
    """)

    result = db.execute(query).mappings().all()
    return [dict(row) for row in result]


@router.get("/measurements")
def get_latest_measurements(db: Session = Depends(get_db)):
    query = text("""
        SELECT TOP 20 *
        FROM vw_SonOlcumler
        ORDER BY OlcumZamani DESC
    """)

    result = db.execute(query).mappings().all()
    return [dict(row) for row in result]


@router.get("/alerts")
def get_open_alerts(db: Session = Depends(get_db)):
    query = text("""
        SELECT TOP 20 *
        FROM vw_AcikAlarmlar
        ORDER BY TetiklenmeZamani DESC
    """)

    result = db.execute(query).mappings().all()
    return [dict(row) for row in result]
