USE IoTFactoryManagement_v2;
GO

/* =========================================================
   ADIM 7: Bakım kayıtları
   Örnek veridir (maliyetler ve açıklamalar uydurmadır).
   Ölçüm verisi 01.01.2026 civarında olduğu için zamanlama buna göre kuruldu:
     - Completed : 2025 sonbahar/kış aylarında yapılmış bakımlar
     - InProgress: 01.01.2026'da devam eden bakımlar (alarmlarla ilgili olanlar)
     - Planned   : ocak-şubat 2026'da planlanan bakımlar
   ========================================================= */

IF EXISTS (SELECT 1 FROM MaintenanceRecords)
    THROW 50020, N'MaintenanceRecords tablosu boş değil. Tekrar eklememek için işlem durduruldu.', 1;

INSERT INTO MaintenanceRecords
    (MachineID, MaintenanceType, StartDate, EndDate, Status, Description, Cost, Notes)
SELECT m.MachineID, v.MaintenanceType, v.StartDate, v.EndDate, v.Status, v.Description, v.Cost, v.Notes
FROM (VALUES
    -- MCH-001 İplik Eğirme Makinesi
    (N'MCH-001', N'Preventive', CAST('2025-11-10T08:00:00' AS DATETIME2), CAST('2025-11-10T12:00:00' AS DATETIME2), N'Completed',
        N'Rulman yağlama ve kayış gerginliği kontrolü', CAST(4500.00 AS DECIMAL(12,2)), N'Periyodik 6 aylık bakım'),
    (N'MCH-001', N'Preventive', CAST('2026-02-10T08:00:00' AS DATETIME2), CAST('2026-02-10T12:00:00' AS DATETIME2), N'Planned',
        N'Rulman yağlama ve kayış gerginliği kontrolü', CAST(4500.00 AS DECIMAL(12,2)), N'Bir sonraki periyodik bakım'),

    -- MCH-002 Dokuma Tezgahı
    (N'MCH-002', N'Inspection', CAST('2025-12-05T09:00:00' AS DATETIME2), CAST('2025-12-05T11:00:00' AS DATETIME2), N'Completed',
        N'Tezgah titreşim ve hava basıncı kontrolü', CAST(1200.00 AS DECIMAL(12,2)), NULL),

    -- MCH-003 Pişirme Fırını
    (N'MCH-003', N'Preventive', CAST('2025-12-12T07:00:00' AS DATETIME2), CAST('2025-12-12T15:00:00' AS DATETIME2), N'Completed',
        N'Fırın brülör temizliği ve ısıtma yağı değişimi', CAST(8200.00 AS DECIMAL(12,2)), N'Yağ numunesi laboratuvara gönderildi'),
    (N'MCH-003', N'Inspection', CAST('2026-01-05T09:00:00' AS DATETIME2), CAST('2026-01-05T12:00:00' AS DATETIME2), N'Planned',
        N'Yağ sıcaklık sensörü doğrulaması ve ısı kontrolü', CAST(1500.00 AS DECIMAL(12,2)), N'Yüksek sıcaklık alarmı sonrası planlandı'),

    -- MCH-004 Paketleme Makinesi
    (N'MCH-004', N'Preventive', CAST('2025-10-20T08:00:00' AS DATETIME2), CAST('2025-10-20T13:00:00' AS DATETIME2), N'Completed',
        N'Sızdırmazlık çenesi ve pnömatik hat bakımı', CAST(3600.00 AS DECIMAL(12,2)), NULL),

    -- MCH-005 Montaj Robotu
    (N'MCH-005', N'Corrective', CAST('2025-12-18T08:30:00' AS DATETIME2), CAST('2025-12-19T16:00:00' AS DATETIME2), N'Completed',
        N'Servo sürücü kartı değişimi', CAST(18750.50 AS DECIMAL(12,2)), N'Arıza sonrası yedek parça ile giderildi'),
    (N'MCH-005', N'Inspection', CAST('2026-01-08T10:00:00' AS DATETIME2), CAST('2026-01-08T13:00:00' AS DATETIME2), N'Planned',
        N'Motor akım sıçraması incelemesi', CAST(2200.00 AS DECIMAL(12,2)), N'Motor akımı alarmı sonrası planlandı'),

    -- MCH-006 Robotlu Kaynak Hücresi
    (N'MCH-006', N'Preventive', CAST('2025-11-25T08:00:00' AS DATETIME2), CAST('2025-11-25T14:00:00' AS DATETIME2), N'Completed',
        N'Kaynak torcu ve tel besleme ünitesi bakımı', CAST(5300.00 AS DECIMAL(12,2)), NULL),

    -- MCH-007 SMT Dizgi Makinesi
    (N'MCH-007', N'Preventive', CAST('2025-12-20T08:00:00' AS DATETIME2), CAST('2025-12-20T14:00:00' AS DATETIME2), N'Completed',
        N'Nozul temizliği ve besleyici kalibrasyonu', CAST(3900.00 AS DECIMAL(12,2)), NULL),
    (N'MCH-007', N'Preventive', CAST('2026-01-20T08:00:00' AS DATETIME2), CAST('2026-01-20T14:00:00' AS DATETIME2), N'Planned',
        N'Vakum filtresi değişimi', CAST(2800.00 AS DECIMAL(12,2)), NULL),

    -- MCH-008 Fonksiyonel Test Cihazı
    (N'MCH-008', N'Inspection', CAST('2025-11-14T09:00:00' AS DATETIME2), CAST('2025-11-14T12:00:00' AS DATETIME2), N'Completed',
        N'Test cihazı kalibrasyonu', CAST(2100.00 AS DECIMAL(12,2)), NULL),
    (N'MCH-008', N'Corrective', CAST('2026-01-01T03:30:00' AS DATETIME2), NULL, N'InProgress',
        N'Kurutucu valf arızasının giderilmesi', NULL, N'Kurutucu basınç alarmı sonrası açıldı'),

    -- MCH-009 CNC Tezgahı
    (N'MCH-009', N'Preventive', CAST('2025-12-01T08:00:00' AS DATETIME2), CAST('2025-12-01T16:00:00' AS DATETIME2), N'Completed',
        N'Spindle yağlama ve soğutma sıvısı değişimi', CAST(6400.00 AS DECIMAL(12,2)), NULL),
    (N'MCH-009', N'Corrective', CAST('2026-01-03T08:00:00' AS DATETIME2), CAST('2026-01-03T16:00:00' AS DATETIME2), N'Planned',
        N'Soğutma yağı sıcaklık yükselişi, soğutucu temizliği', CAST(3200.00 AS DECIMAL(12,2)), N'Yağ sıcaklığı alarmı sonrası planlandı'),

    -- MCH-010 Hidrolik Pres
    (N'MCH-010', N'Preventive', CAST('2025-09-30T08:00:00' AS DATETIME2), CAST('2025-09-30T17:00:00' AS DATETIME2), N'Completed',
        N'Hidrolik yağ ve filtre değişimi', CAST(9800.00 AS DECIMAL(12,2)), NULL),
    (N'MCH-010', N'Inspection', CAST('2026-01-01T02:45:00' AS DATETIME2), NULL, N'InProgress',
        N'Hidrolik basınç ayar vanası kontrolü', NULL, N'Yüksek basınç alarmı sonrası açıldı')
) AS v (MachineCode, MaintenanceType, StartDate, EndDate, Status, Description, Cost, Notes)
JOIN Machines m ON m.MachineCode = v.MachineCode;

IF @@ROWCOUNT <> 17
    THROW 50021, N'17 bakım kaydı eklenemedi. Önce 03_seed_machines.sql çalıştırılmalı.', 1;
GO

/* Kontrol 1: durum ve tür dağılımı */
SELECT Status, MaintenanceType, COUNT(*) AS KayitSayisi, SUM(Cost) AS ToplamMaliyet
FROM MaintenanceRecords
GROUP BY Status, MaintenanceType
ORDER BY Status, MaintenanceType;
GO

/* Kontrol 2: makine bazında bakım geçmişi */
SELECT f.FactoryName, m.MachineCode, m.MachineName,
       r.MaintenanceType, r.Status, r.StartDate, r.EndDate, r.Cost, r.Description
FROM MaintenanceRecords r
JOIN Machines        m ON m.MachineID        = r.MachineID
JOIN ProductionLines l ON l.ProductionLineID = m.ProductionLineID
JOIN Factories       f ON f.FactoryID        = l.FactoryID
ORDER BY m.MachineCode, r.StartDate;
GO
