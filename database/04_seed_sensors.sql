USE IoTFactoryManagement_v2;
GO

/* =========================================================
   ADIM 4: Sensör tipleri ve sensörler (her makineye 1 sensör, toplam 10)
   Excel'de 7 sensör kolonu var, 10 makine var; bazı kolonlar iki makinede kullanılıyor.

     Makine                      Sensör   Excel kolonu
     MCH-001 İplik Eğirme        SNS-001  Motor_current
     MCH-002 Dokuma Tezgahı      SNS-002  TP2
     MCH-003 Pişirme Fırını      SNS-003  Oil_temperature
     MCH-004 Paketleme Makinesi  SNS-004  TP3
     MCH-005 Montaj Robotu       SNS-005  Motor_current   (tekrar)
     MCH-006 Kaynak Hücresi      SNS-006  Reservoirs
     MCH-007 SMT Dizgi           SNS-007  H1
     MCH-008 Test Cihazı         SNS-008  DV_pressure
     MCH-009 CNC Tezgahı         SNS-009  Oil_temperature (tekrar)
     MCH-010 Hidrolik Pres       SNS-010  TP2             (tekrar)

   Hangi sensörün hangi Excel kolonundan veri alacağı 05_import_measurements.sql içinde
   da aynı şekilde yazılıdır. Birini değiştirirsen diğerini de değiştir.
   ========================================================= */

/* Temizlik: önceki sensör, ölçüm ve sensör tipi kayıtları silinir.
   Fabrikalar, hatlar ve makineler silinmez. */
DELETE FROM Alerts;
DELETE FROM Measurements;
DELETE FROM Sensors;
DELETE FROM SensorTypes;
GO

/* Sensör tipleri */
INSERT INTO SensorTypes (TypeName, Unit, Description)
VALUES
    (N'Basınç Sensörü',   N'bar', N'Hava veya hidrolik basınç ölçümü'),
    (N'Sıcaklık Sensörü', N'°C',  N'Sıcaklık ölçümü'),
    (N'Akım Sensörü',     N'A',   N'Elektrik akımı ölçümü');
GO

/* Sensörler */
INSERT INTO Sensors (MachineID, SensorTypeID, SensorCode, SensorName, Description)
SELECT m.MachineID, t.SensorTypeID, v.SensorCode, v.SensorName, v.Description
FROM (VALUES
    (N'MCH-001', N'SNS-001', N'Akım Sensörü',     N'Eğirme Motoru Akım Sensörü',
        N'Motor akımı ölçümü (kaynak kolon: Motor_current)'),
    (N'MCH-002', N'SNS-002', N'Basınç Sensörü',   N'Tezgah Hava Basınç Sensörü',
        N'Hava basıncı ölçümü (kaynak kolon: TP2)'),
    (N'MCH-003', N'SNS-003', N'Sıcaklık Sensörü', N'Fırın Yağ Sıcaklık Sensörü',
        N'Yağ sıcaklığı ölçümü (kaynak kolon: Oil_temperature)'),
    (N'MCH-004', N'SNS-004', N'Basınç Sensörü',   N'Pnömatik Panel Basınç Sensörü',
        N'Pnömatik panel basıncı (kaynak kolon: TP3)'),
    (N'MCH-005', N'SNS-005', N'Akım Sensörü',     N'Robot Motoru Akım Sensörü',
        N'Motor akımı ölçümü (kaynak kolon: Motor_current)'),
    (N'MCH-006', N'SNS-006', N'Basınç Sensörü',   N'Hava Tankı Basınç Sensörü',
        N'Hava tankı basıncı (kaynak kolon: Reservoirs)'),
    (N'MCH-007', N'SNS-007', N'Basınç Sensörü',   N'Filtre Basınç Sensörü',
        N'Filtre boşaltma basıncı (kaynak kolon: H1)'),
    (N'MCH-008', N'SNS-008', N'Basınç Sensörü',   N'Kurutucu Basınç Sensörü',
        N'Kurutucu boşaltma basınç düşüşü (kaynak kolon: DV_pressure)'),
    (N'MCH-009', N'SNS-009', N'Sıcaklık Sensörü', N'Soğutma Yağı Sıcaklık Sensörü',
        N'Yağ sıcaklığı ölçümü (kaynak kolon: Oil_temperature)'),
    (N'MCH-010', N'SNS-010', N'Basınç Sensörü',   N'Hidrolik Basınç Sensörü',
        N'Hidrolik hat basıncı (kaynak kolon: TP2)')
) AS v (MachineCode, SensorCode, TypeName, SensorName, Description)
JOIN Machines    m ON m.MachineCode = v.MachineCode
JOIN SensorTypes t ON t.TypeName    = v.TypeName;

IF @@ROWCOUNT <> 10
    THROW 50002, N'10 sensör eklenemedi. Önce 03_seed_machines.sql çalıştırılmalı.', 1;
GO

/* Kontrol */
SELECT f.FactoryCode, l.LineCode, m.MachineCode, m.MachineName,
       s.SensorCode, s.SensorName, t.TypeName, t.Unit
FROM Sensors s
JOIN SensorTypes     t ON t.SensorTypeID     = s.SensorTypeID
JOIN Machines        m ON m.MachineID        = s.MachineID
JOIN ProductionLines l ON l.ProductionLineID = m.ProductionLineID
JOIN Factories       f ON f.FactoryID        = l.FactoryID
ORDER BY s.SensorCode;
GO
