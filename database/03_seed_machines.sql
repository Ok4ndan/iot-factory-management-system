USE IoTFactoryManagement_v2;
GO

/* =========================================================
   ADIM 3: Makineler (her hatta 1 makine, toplam 10)
   Hat kodları HAT-01 / HAT-02 olarak kullanıldı.
   ========================================================= */

/* Temizlik: önceki denemelerden kalan makine/sensör/ölçüm kayıtları silinir.
   Fabrikalar, hatlar ve sensör tipleri silinmez. */
DELETE FROM Alerts;
DELETE FROM Measurements;
DELETE FROM Sensors;
DELETE FROM Machines;
GO

INSERT INTO Machines (ProductionLineID, MachineCode, MachineName, InstallationDate, Status, Description)
SELECT l.ProductionLineID, v.MachineCode, v.MachineName, v.InstallationDate, N'Active', v.Description
FROM (VALUES
    (N'MCH-001', N'İplik Eğirme Makinesi',  N'FAB-001', N'HAT-01', CAST('2019-03-15' AS DATE), N'İplik eğirme ve bükme makinesi'),
    (N'MCH-002', N'Dokuma Tezgahı',         N'FAB-001', N'HAT-02', CAST('2019-06-20' AS DATE), N'Kumaş dokuma tezgahı'),
    (N'MCH-003', N'Pişirme Fırını',         N'FAB-002', N'HAT-01', CAST('2020-01-10' AS DATE), N'Gıda ürünleri pişirme fırını'),
    (N'MCH-004', N'Paketleme Makinesi',     N'FAB-002', N'HAT-02', CAST('2020-04-05' AS DATE), N'Ürün paketleme ve etiketleme makinesi'),
    (N'MCH-005', N'Montaj Robotu',          N'FAB-003', N'HAT-01', CAST('2018-09-12' AS DATE), N'Ana araç montaj robotu'),
    (N'MCH-006', N'Robotlu Kaynak Hücresi', N'FAB-003', N'HAT-02', CAST('2018-11-30' AS DATE), N'Robot kollu kaynak hücresi'),
    (N'MCH-007', N'SMT Dizgi Makinesi',     N'FAB-004', N'HAT-01', CAST('2021-02-18' AS DATE), N'Elektronik kart komponent dizgi makinesi'),
    (N'MCH-008', N'Fonksiyonel Test Cihazı',N'FAB-004', N'HAT-02', CAST('2021-05-25' AS DATE), N'Ürün test ve kalite kontrol cihazı'),
    (N'MCH-009', N'CNC Tezgahı',            N'FAB-005', N'HAT-01', CAST('2017-08-08' AS DATE), N'CNC işleme tezgahı'),
    (N'MCH-010', N'Hidrolik Pres',          N'FAB-005', N'HAT-02', CAST('2017-10-14' AS DATE), N'Metal presleme makinesi')
) AS v (MachineCode, MachineName, FactoryCode, LineCode, InstallationDate, Description)
JOIN Factories       f ON f.FactoryCode = v.FactoryCode
JOIN ProductionLines l ON l.FactoryID   = f.FactoryID
                      AND l.LineCode    = v.LineCode;

IF @@ROWCOUNT <> 10
    THROW 50001, N'10 makine eklenemedi. Fabrika (FAB-001..005) ve hat (HAT-01, HAT-02) kodlarını kontrol et.', 1;
GO

/* Kontrol */
SELECT f.FactoryCode, f.FactoryName, l.LineCode, l.LineName, m.MachineCode, m.MachineName, m.Status
FROM Machines m
JOIN ProductionLines l ON l.ProductionLineID = m.ProductionLineID
JOIN Factories       f ON f.FactoryID        = l.FactoryID
ORDER BY f.FactoryCode, l.LineCode;
GO
