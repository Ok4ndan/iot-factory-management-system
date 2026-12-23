USE IoTFactoryManagement_v2;
GO

/* =========================================================
   ADIM 8: Web sitesi için VIEW'lar ve bir stored procedure (Türkçe sürüm)
   Web tarafı karmaşık JOIN yazmak yerine bu VIEW'ları sorgular.
   Script tekrar çalıştırılabilir.

   Bu sürümde:
     - VIEW adları, kolon adları ve procedure adı Türkçe (Türkçe karakter kullanılmadı,
       böylece web kodunda köşeli parantez gerekmez: FabrikaAdi, MakineDurumu vb.)
     - Durum, önem derecesi ve bakım türü gibi değerler görünümde Türkçe gösterilir
       (örn. Open -> Açık). Tablolardaki asıl veriler İngilizce kalır, CHECK kısıtları bozulmaz.
   ========================================================= */

/* Eski İngilizce adlı nesneler varsa silinir (önceki 08 çalıştırıldıysa) */
DROP VIEW IF EXISTS vw_Hierarchy, vw_MachineSummary, vw_LatestMeasurements, vw_SensorReadings,
                    vw_OpenAlerts, vw_AlertDetails, vw_MaintenanceHistory;
DROP PROCEDURE IF EXISTS usp_GetSensorMeasurements;
GO

/* 1) Fabrika > Hat > Makine > Sensör hiyerarşisi
      Kullanım: ana sayfa ağacı, filtre listeleri */
CREATE OR ALTER VIEW vw_Hiyerarsi AS
SELECT f.FactoryID AS FabrikaID, f.FactoryCode AS FabrikaKodu, f.FactoryName AS FabrikaAdi, f.City AS Sehir,
       l.ProductionLineID AS UretimHattiID, l.LineCode AS HatKodu, l.LineName AS HatAdi,
       m.MachineID AS MakineID, m.MachineCode AS MakineKodu, m.MachineName AS MakineAdi,
       CASE m.Status WHEN N'Active'      THEN N'Aktif'
                     WHEN N'Inactive'    THEN N'Pasif'
                     WHEN N'Maintenance' THEN N'Bakımda'
                     ELSE m.Status END AS MakineDurumu,
       s.SensorID AS SensorID, s.SensorCode AS SensorKodu, s.SensorName AS SensorAdi,
       CASE s.Status WHEN N'Active'   THEN N'Aktif'
                     WHEN N'Inactive' THEN N'Pasif'
                     WHEN N'Faulty'   THEN N'Arızalı'
                     ELSE s.Status END AS SensorDurumu,
       t.TypeName AS SensorTuru, t.Unit AS Birim
FROM Factories f
LEFT JOIN ProductionLines l ON l.FactoryID        = f.FactoryID
LEFT JOIN Machines        m ON m.ProductionLineID = l.ProductionLineID
LEFT JOIN Sensors         s ON s.MachineID        = m.MachineID
LEFT JOIN SensorTypes     t ON t.SensorTypeID     = s.SensorTypeID;
GO

/* 2) Makine özeti (dashboard kartları)
      Sensör sayısı, açık/görülmüş alarm sayısı, devam eden ve sonraki bakım */
CREATE OR ALTER VIEW vw_MakineOzeti AS
SELECT f.FactoryName AS FabrikaAdi, l.LineName AS HatAdi,
       m.MachineID AS MakineID, m.MachineCode AS MakineKodu, m.MachineName AS MakineAdi,
       CASE m.Status WHEN N'Active'      THEN N'Aktif'
                     WHEN N'Inactive'    THEN N'Pasif'
                     WHEN N'Maintenance' THEN N'Bakımda'
                     ELSE m.Status END AS MakineDurumu,
       (SELECT COUNT(*) FROM Sensors s WHERE s.MachineID = m.MachineID) AS SensorSayisi,
       (SELECT COUNT(*) FROM Alerts a WHERE a.MachineID = m.MachineID AND a.Status = N'Open')         AS AcikAlarmSayisi,
       (SELECT COUNT(*) FROM Alerts a WHERE a.MachineID = m.MachineID AND a.Status = N'Acknowledged') AS GorulmusAlarmSayisi,
       (SELECT COUNT(*) FROM MaintenanceRecords r WHERE r.MachineID = m.MachineID AND r.Status = N'InProgress') AS DevamEdenBakimSayisi,
       (SELECT MAX(r.EndDate)   FROM MaintenanceRecords r WHERE r.MachineID = m.MachineID AND r.Status = N'Completed') AS SonBakimTarihi,
       (SELECT MIN(r.StartDate) FROM MaintenanceRecords r WHERE r.MachineID = m.MachineID AND r.Status = N'Planned')   AS SonrakiBakimTarihi
FROM Machines m
JOIN ProductionLines l ON l.ProductionLineID = m.ProductionLineID
JOIN Factories       f ON f.FactoryID        = l.FactoryID;
GO

/* 3) Her sensörün son ölçümü (canlı durum paneli) */
CREATE OR ALTER VIEW vw_SonOlcumler AS
WITH Sirali AS (
    SELECT ms.*,
           ROW_NUMBER() OVER (PARTITION BY ms.SensorID ORDER BY ms.MeasurementTime DESC) AS sn
    FROM Measurements ms
)
SELECT f.FactoryName AS FabrikaAdi, m.MachineID AS MakineID, m.MachineName AS MakineAdi,
       s.SensorID AS SensorID, s.SensorCode AS SensorKodu, s.SensorName AS SensorAdi, t.Unit AS Birim,
       r.MeasurementTime AS OlcumZamani, r.Value AS Deger, r.IsValid AS Gecerli
FROM Sirali r
JOIN Sensors         s ON s.SensorID         = r.SensorID
JOIN SensorTypes     t ON t.SensorTypeID     = s.SensorTypeID
JOIN Machines        m ON m.MachineID        = s.MachineID
JOIN ProductionLines l ON l.ProductionLineID = m.ProductionLineID
JOIN Factories       f ON f.FactoryID        = l.FactoryID
WHERE r.sn = 1;
GO

/* 4) Ölçümler, isimleriyle (grafikler için). Web: WHERE SensorID = ... */
CREATE OR ALTER VIEW vw_SensorOlcumleri AS
SELECT ms.MeasurementID AS OlcumID, s.SensorID AS SensorID, s.SensorCode AS SensorKodu, s.SensorName AS SensorAdi,
       m.MachineID AS MakineID, m.MachineName AS MakineAdi, t.Unit AS Birim,
       ms.MeasurementTime AS OlcumZamani, ms.Value AS Deger, ms.IsValid AS Gecerli, ms.SourceFile AS KaynakDosya
FROM Measurements ms
JOIN Sensors     s ON s.SensorID     = ms.SensorID
JOIN SensorTypes t ON t.SensorTypeID = s.SensorTypeID
JOIN Machines    m ON m.MachineID    = s.MachineID;
GO

/* 5) Tüm alarmlar, fabrika/makine/sensör bilgisiyle */
CREATE OR ALTER VIEW vw_AlarmDetaylari AS
SELECT a.AlertID AS AlarmID, f.FactoryName AS FabrikaAdi, l.LineName AS HatAdi,
       m.MachineID AS MakineID, m.MachineCode AS MakineKodu, m.MachineName AS MakineAdi,
       s.SensorID AS SensorID, s.SensorCode AS SensorKodu, s.SensorName AS SensorAdi,
       a.AlertType AS AlarmTuru,
       CASE a.Severity WHEN N'Low'      THEN N'Düşük'
                       WHEN N'Medium'   THEN N'Orta'
                       WHEN N'High'     THEN N'Yüksek'
                       WHEN N'Critical' THEN N'Kritik'
                       ELSE a.Severity END AS OnemDerecesi,
       a.Message AS Mesaj,
       CASE a.Status WHEN N'Open'         THEN N'Açık'
                     WHEN N'Acknowledged' THEN N'Görüldü'
                     WHEN N'Resolved'     THEN N'Çözüldü'
                     ELSE a.Status END AS Durum,
       a.TriggeredAt AS TetiklenmeZamani, a.ActualValue AS GercekDeger,
       a.ResolvedAt AS CozumZamani, a.ResolutionNote AS CozumNotu
FROM Alerts a
JOIN Machines        m ON m.MachineID        = a.MachineID
JOIN ProductionLines l ON l.ProductionLineID = m.ProductionLineID
JOIN Factories       f ON f.FactoryID        = l.FactoryID
LEFT JOIN Sensors    s ON s.SensorID         = a.SensorID;
GO

/* 6) Açık ve görülmüş alarmlar (alarm listesi sayfası) */
CREATE OR ALTER VIEW vw_AcikAlarmlar AS
SELECT *
FROM vw_AlarmDetaylari
WHERE Durum IN (N'Açık', N'Görüldü');
GO

/* 7) Bakım geçmişi, makine ve fabrika bilgisiyle */
CREATE OR ALTER VIEW vw_BakimGecmisi AS
SELECT r.MaintenanceID AS BakimID, f.FactoryName AS FabrikaAdi, l.LineName AS HatAdi,
       m.MachineID AS MakineID, m.MachineCode AS MakineKodu, m.MachineName AS MakineAdi,
       CASE r.MaintenanceType WHEN N'Preventive' THEN N'Önleyici'
                              WHEN N'Corrective' THEN N'Düzeltici'
                              WHEN N'Inspection' THEN N'Denetim'
                              ELSE r.MaintenanceType END AS BakimTuru,
       CASE r.Status WHEN N'Planned'    THEN N'Planlandı'
                     WHEN N'InProgress' THEN N'Devam Ediyor'
                     WHEN N'Completed'  THEN N'Tamamlandı'
                     ELSE r.Status END AS Durum,
       r.StartDate AS BaslangicTarihi, r.EndDate AS BitisTarihi,
       r.Cost AS Maliyet, r.Description AS Aciklama, r.Notes AS Notlar
FROM MaintenanceRecords r
JOIN Machines        m ON m.MachineID        = r.MachineID
JOIN ProductionLines l ON l.ProductionLineID = m.ProductionLineID
JOIN Factories       f ON f.FactoryID        = l.FactoryID;
GO

/* 8) Stored procedure: bir sensörün ölçümleri (isteğe bağlı tarih aralığı) */
CREATE OR ALTER PROCEDURE usp_SensorOlcumleriGetir
    @SensorID  INT,
    @Baslangic DATETIME2 = NULL,
    @Bitis     DATETIME2 = NULL
AS
BEGIN
    SET NOCOUNT ON;

    SELECT MeasurementTime AS OlcumZamani, Value AS Deger, IsValid AS Gecerli
    FROM Measurements
    WHERE SensorID = @SensorID
      AND (@Baslangic IS NULL OR MeasurementTime >= @Baslangic)
      AND (@Bitis     IS NULL OR MeasurementTime <= @Bitis)
    ORDER BY MeasurementTime;
END;
GO

/* =========================================================
   Kontrol sorguları
   ========================================================= */
SELECT * FROM vw_MakineOzeti ORDER BY MakineKodu;
GO
SELECT * FROM vw_SonOlcumler ORDER BY MakineAdi;
GO
SELECT AlarmID, MakineAdi, AlarmTuru, OnemDerecesi, Durum, TetiklenmeZamani, GercekDeger FROM vw_AcikAlarmlar ORDER BY Durum, OnemDerecesi;
GO
SELECT OlcumZamani, Deger FROM vw_SensorOlcumleri WHERE SensorID = 1 AND OlcumZamani <= '2026-01-01T00:10:00' ORDER BY OlcumZamani;
GO
EXEC usp_SensorOlcumleriGetir @SensorID = 1, @Baslangic = '2026-01-01T00:00:00', @Bitis = '2026-01-01T00:10:00';
GO
SELECT * FROM vw_BakimGecmisi ORDER BY MakineKodu, BaslangicTarihi;
GO
