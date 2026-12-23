
from datetime import datetime
from typing import Optional

from fastapi import APIRouter, Depends, HTTPException, Query
from sqlalchemy.orm import Session
from sqlalchemy import text

from database import get_db

router = APIRouter(
    prefix="/api/sensors",
    tags=["Sensors"]
)


@router.get("/")
def get_sensors(db: Session = Depends(get_db)):
    query = text("""
        SELECT DISTINCT
            SensorID,
            SensorKodu,
            SensorAdi,
            SensorTuru,
            Birim,
            MakineID,
            MakineAdi,
            FabrikaAdi,
            HatAdi,
            SensorDurumu
        FROM vw_Hiyerarsi
        WHERE SensorID IS NOT NULL
        ORDER BY SensorAdi
    """)

    rows = db.execute(query).mappings().all()
    return [dict(row) for row in rows]


@router.get("/{sensor_id}/measurements")
def get_sensor_measurements(
    sensor_id: int,
    start: Optional[datetime] = Query(default=None),
    end: Optional[datetime] = Query(default=None),
    limit: int = Query(default=1000, ge=1, le=10000),
    db: Session = Depends(get_db)
):
    sensor_query = text("""
        SELECT SensorID, SensorAdi, SensorKodu, Birim
        FROM vw_Hiyerarsi
        WHERE SensorID = :sensor_id
    """)

    sensor = db.execute(
        sensor_query,
        {"sensor_id": sensor_id}
    ).mappings().first()

    if sensor is None:
        raise HTTPException(
            status_code=404,
            detail="Sensör bulunamadı."
        )

    if start and end and start > end:
        raise HTTPException(
            status_code=400,
            detail="Başlangıç tarihi bitiş tarihinden sonra olamaz."
        )

    measurement_query = text("""
        SELECT TOP (:limit)
            OlcumZamani,
            Deger,
            Gecerli
        FROM vw_SensorOlcumleri
        WHERE SensorID = :sensor_id
          AND (:start IS NULL OR OlcumZamani >= :start)
          AND (:end IS NULL OR OlcumZamani <= :end)
        ORDER BY OlcumZamani ASC
    """)

    rows = db.execute(
        measurement_query,
        {
            "sensor_id": sensor_id,
            "start": start,
            "end": end,
            "limit": limit
        }
    ).mappings().all()

    return {
        "sensor": dict(sensor),
        "count": len(rows),
        "measurements": [dict(row) for row in rows]
    }
