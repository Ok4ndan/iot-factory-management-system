USE IoTFactoryManagement_v2;
GO

/* =========================================================
   ADIM 6: Alarmlar
   Alarmlar gerçek ölçümlerden üretilir, hiçbir ölçüm değeri değiştirilmedi.
   Her sensörün bir eşik kuralı var. Değer eşiği aşınca alarm açılır.
   Ardışık aşımlar tek alarm olayı sayılır (olay ilk aşan ölçümde başlar,
   değer eşiğin altına dönünce biter).

   Kurallar (sensör, alarm türü, önem, eşik):
     SNS-001 Yüksek Motor Akımı           Medium    > 6.25 A
     SNS-002 Yüksek Basınç                High      > 10.4 bar
     SNS-003 Yüksek Yağ Sıcaklığı         High      > 67 °C
     SNS-004 Yüksek Pnömatik Panel Basıncı Medium   > 10.1 bar
     SNS-005 Yüksek Motor Akımı           Medium    > 6.25 A
     SNS-006 Yüksek Tank Basıncı          Medium    > 10.1 bar
     SNS-007 Yüksek Filtre Basıncı        Low       > 10.1 bar
     SNS-008 Kurutucu Basınç Aşımı        Critical  > 1 bar
     SNS-009 Yüksek Yağ Sıcaklığı         High      > 67 °C
     SNS-010 Yüksek Hidrolik Basınç       High      > 10.4 bar

   Alarm durumu (demo için web sitesinde çeşitlilik olsun diye):
     - Her sensörün en son alarmı: High/Critical ise Open, Medium ise Acknowledged
     - Diğer tüm alarmlar Resolved (kapanış zamanı = değerin eşiğin altına döndüğü ilk ölçüm)
   ========================================================= */

IF EXISTS (SELECT 1 FROM Alerts)
    THROW 50010, N'Alerts tablosu boş değil. Tekrar eklememek için işlem durduruldu.', 1;

IF NOT EXISTS (SELECT 1 FROM Measurements)
    THROW 50011, N'Measurements tablosu boş. Önce 05_import_measurements.sql çalıştırılmalı.', 1;

WITH Rules AS (
    SELECT * FROM (VALUES
        (N'SNS-001', N'Yüksek Motor Akımı',            N'Medium',   6.25, N'A'),
        (N'SNS-002', N'Yüksek Basınç',                 N'High',    10.4,  N'bar'),
        (N'SNS-003', N'Yüksek Yağ Sıcaklığı',          N'High',    67,    N'°C'),
        (N'SNS-004', N'Yüksek Pnömatik Panel Basıncı', N'Medium',  10.1,  N'bar'),
        (N'SNS-005', N'Yüksek Motor Akımı',            N'Medium',   6.25, N'A'),
        (N'SNS-006', N'Yüksek Tank Basıncı',           N'Medium',  10.1,  N'bar'),
        (N'SNS-007', N'Yüksek Filtre Basıncı',         N'Low',     10.1,  N'bar'),
        (N'SNS-008', N'Kurutucu Basınç Aşımı',         N'Critical', 1,    N'bar'),
        (N'SNS-009', N'Yüksek Yağ Sıcaklığı',          N'High',    67,    N'°C'),
        (N'SNS-010', N'Yüksek Hidrolik Basınç',        N'High',    10.4,  N'bar')
    ) AS v (SensorCode, AlertType, Severity, Threshold, Unit)
),
Base AS (
    -- Her ölçüme sensörün kuralı ve bir önceki ölçüm değeri eklenir
    SELECT s.SensorID, s.MachineID, ms.MeasurementID, ms.MeasurementTime, ms.Value,
           r.AlertType, r.Severity, r.Threshold, r.Unit,
           LAG(ms.Value) OVER (PARTITION BY ms.SensorID ORDER BY ms.MeasurementTime) AS PrevValue
    FROM Measurements ms
    JOIN Sensors s ON s.SensorID   = ms.SensorID
    JOIN Rules   r ON r.SensorCode = s.SensorCode
),
Starts AS (
    -- Alarm olayının başladığı ölçümler: eşik aşıldı ve bir önceki ölçüm eşik altındaydı
    SELECT * FROM Base
    WHERE Value > Threshold
      AND (PrevValue IS NULL OR PrevValue <= Threshold)
),
Episodes AS (
    SELECT st.*,
           e.EndTime,
           p.PeakValue,
           ROW_NUMBER() OVER (PARTITION BY st.SensorID ORDER BY st.MeasurementTime DESC) AS rn
    FROM Starts st
    OUTER APPLY (               -- olay ne zaman bitti: eşiğin altına dönen ilk ölçüm
        SELECT MIN(x.MeasurementTime) AS EndTime
        FROM Measurements x
        WHERE x.SensorID = st.SensorID
          AND x.MeasurementTime > st.MeasurementTime
          AND x.Value <= st.Threshold
    ) e
    OUTER APPLY (               -- olay sırasındaki en yüksek değer
        SELECT MAX(x.Value) AS PeakValue
        FROM Measurements x
        WHERE x.SensorID = st.SensorID
          AND x.MeasurementTime >= st.MeasurementTime
          AND (e.EndTime IS NULL OR x.MeasurementTime < e.EndTime)
    ) p
),
Final AS (
    SELECT *,
           CASE WHEN rn = 1 AND Severity IN (N'High', N'Critical') THEN N'Open'
                WHEN rn = 1 AND Severity = N'Medium'               THEN N'Acknowledged'
                ELSE N'Resolved' END AS NewStatus
    FROM Episodes
)
INSERT INTO Alerts (MachineID, SensorID, MeasurementID, AlertType, Severity, Message,
                    TriggeredAt, ActualValue, Status, ResolvedAt, ResolutionNote)
SELECT MachineID, SensorID, MeasurementID, AlertType, Severity,
       CONCAT(AlertType, N': ',
              FORMAT(Value, N'0.###', N'en-US'), N' ', Unit,
              N' (eşik ', FORMAT(Threshold, N'0.###', N'en-US'), N' ', Unit,
              N', tepe değer ', FORMAT(PeakValue, N'0.###', N'en-US'), N' ', Unit, N')'),
       MeasurementTime,
       Value,
       NewStatus,
       CASE WHEN NewStatus = N'Resolved' THEN EndTime END,
       CASE WHEN NewStatus = N'Resolved' THEN N'Değer eşiğin altına döndü, alarm kapandı.' END
FROM Final;
GO

/* Kontrol 1: durum ve önem dağılımı */
SELECT Status, Severity, COUNT(*) AS AlarmSayisi
FROM Alerts
GROUP BY Status, Severity
ORDER BY Status, Severity;
GO

/* Kontrol 2: açık ve görülmüş alarmlar, fabrika/makine bilgisiyle */
SELECT f.FactoryName, m.MachineName, a.AlertType, a.Severity, a.Status,
       a.TriggeredAt, a.ActualValue, a.Message
FROM Alerts a
JOIN Machines        m ON m.MachineID        = a.MachineID
JOIN ProductionLines l ON l.ProductionLineID = m.ProductionLineID
JOIN Factories       f ON f.FactoryID        = l.FactoryID
WHERE a.Status IN (N'Open', N'Acknowledged')
ORDER BY a.Status, a.Severity DESC, a.TriggeredAt;
GO
