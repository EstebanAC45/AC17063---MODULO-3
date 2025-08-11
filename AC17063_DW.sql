
-- Crear la base de datos del DW
CREATE DATABASE TailSpinToys_DW;
GO

USE TailSpinToys_DW;
GO

-- =====================================================
-- 2. DIMENSIÓN TIEMPO (5 AÑOS DE DATOS)
-- =====================================================

-- Crear dimensión tiempo
CREATE TABLE DimTime (
    TimeKey INT IDENTITY(1,1) PRIMARY KEY,
    Date DATE NOT NULL,
    Year INT NOT NULL,
    Quarter INT NOT NULL,
    QuarterName VARCHAR(10) NOT NULL,
    Month INT NOT NULL,
    MonthName VARCHAR(20) NOT NULL,
    MonthNameShort VARCHAR(3) NOT NULL,
    WeekOfYear INT NOT NULL,
    DayOfMonth INT NOT NULL,
    DayOfYear INT NOT NULL,
    DayOfWeek INT NOT NULL,
    DayName VARCHAR(20) NOT NULL,
    DayNameShort VARCHAR(3) NOT NULL,
    IsWeekend BIT NOT NULL,
    IsHoliday BIT NOT NULL,
    FiscalYear INT NOT NULL,
    FiscalQuarter INT NOT NULL,
    CreatedDate DATETIME2 DEFAULT GETDATE(),
    ModifiedDate DATETIME2 DEFAULT GETDATE()
);

-- =====================================================
-- 3. DIMENSIÓN PRODUCTO (SCD2)
-- =====================================================

CREATE TABLE DimProduct (
    ProductKey INT IDENTITY(1,1) PRIMARY KEY,
    ProductID INT NOT NULL, -- Business Key
    ProductSKU VARCHAR(50) NOT NULL,
    ProductName VARCHAR(255) NOT NULL,
    ProductCategory VARCHAR(100) NOT NULL,
    ItemGroup VARCHAR(100),
    KitType VARCHAR(50),
    Channels VARCHAR(100), -- Dimensión basura candidata
    Demographic VARCHAR(100), -- Dimensión basura candidata
    RetailPrice DECIMAL(10,2),
    -- Campos SCD2
    EffectiveDate DATETIME2 NOT NULL DEFAULT GETDATE(),
    ExpiryDate DATETIME2 NULL,
    IsCurrent BIT NOT NULL DEFAULT 1,
    CreatedDate DATETIME2 DEFAULT GETDATE(),
    ModifiedDate DATETIME2 DEFAULT GETDATE()
);

-- Índices para optimizar SCD2
CREATE INDEX IX_DimProduct_ProductID_IsCurrent ON DimProduct(ProductID, IsCurrent);
CREATE INDEX IX_DimProduct_EffectiveDate ON DimProduct(EffectiveDate);

-- =====================================================
-- 4. DIMENSIÓN GEOGRAFÍA (SCD2) - Combinando Region y State
-- =====================================================

CREATE TABLE DimGeography (
    GeographyKey INT IDENTITY(1,1) PRIMARY KEY,
    StateID INT NOT NULL, -- Business Key
    StateCode VARCHAR(10) NOT NULL,
    StateName VARCHAR(100) NOT NULL,
    TimeZone VARCHAR(50),
    RegionID INT NOT NULL,
    RegionName VARCHAR(100) NOT NULL,
    -- Campos SCD2
    EffectiveDate DATETIME2 NOT NULL DEFAULT GETDATE(),
    ExpiryDate DATETIME2 NULL,
    IsCurrent BIT NOT NULL DEFAULT 1,
    CreatedDate DATETIME2 DEFAULT GETDATE(),
    ModifiedDate DATETIME2 DEFAULT GETDATE()
);

CREATE INDEX IX_DimGeography_StateID_IsCurrent ON DimGeography(StateID, IsCurrent);

-- =====================================================
-- 5. DIMENSIÓN OFICINA DE VENTAS (SCD2)
-- =====================================================

CREATE TABLE DimSalesOffice (
    SalesOfficeKey INT IDENTITY(1,1) PRIMARY KEY,
    SalesOfficeID INT NOT NULL, -- Business Key
    AddressLine1 VARCHAR(255),
    AddressLine2 VARCHAR(255),
    City VARCHAR(100),
    StateID INT,
    PostalCode VARCHAR(20),
    Telephone VARCHAR(30),
    Facsimile VARCHAR(30),
    Email VARCHAR(100),
    -- Campos SCD2
    EffectiveDate DATETIME2 NOT NULL DEFAULT GETDATE(),
    ExpiryDate DATETIME2 NULL,
    IsCurrent BIT NOT NULL DEFAULT 1,
    CreatedDate DATETIME2 DEFAULT GETDATE(),
    ModifiedDate DATETIME2 DEFAULT GETDATE()
);

CREATE INDEX IX_DimSalesOffice_SalesOfficeID_IsCurrent ON DimSalesOffice(SalesOfficeID, IsCurrent);

-- =====================================================
-- 6. DIMENSIÓN BASURA - PROMOCIONES Y CANALES
-- =====================================================

CREATE TABLE DimJunkPromotion (
    JunkPromotionKey INT IDENTITY(1,1) PRIMARY KEY,
    PromotionCode VARCHAR(50) NOT NULL,
    PromotionDescription VARCHAR(255),
    HasDiscount BIT NOT NULL,
    DiscountType VARCHAR(50),
    -- Campos SCD2
    EffectiveDate DATETIME2 NOT NULL DEFAULT GETDATE(),
    ExpiryDate DATETIME2 NULL,
    IsCurrent BIT NOT NULL DEFAULT 1,
    CreatedDate DATETIME2 DEFAULT GETDATE(),
    ModifiedDate DATETIME2 DEFAULT GETDATE()
);

-- =====================================================
-- 7. TABLA DE HECHOS - VENTAS
-- =====================================================

CREATE TABLE FactSales (
    SalesKey BIGINT IDENTITY(1,1) PRIMARY KEY,
    
    -- Claves foráneas a dimensiones
    TimeKey INT NOT NULL,
    ProductKey INT NOT NULL,
    GeographyKey INT NOT NULL,
    SalesOfficeKey INT NULL,
    JunkPromotionKey INT NOT NULL,
    
    -- Claves de negocio para auditoría
    OrderNumber VARCHAR(50) NOT NULL,
    OrderDate DATE NOT NULL,
    ShipDate DATE NULL,
    
    -- Medidas
    Quantity INT NOT NULL,
    UnitPrice DECIMAL(10,2) NOT NULL,
    DiscountAmount DECIMAL(10,2) DEFAULT 0,
    
    -- Medidas calculadas
    GrossSales AS (Quantity * UnitPrice),
    NetSales AS (Quantity * UnitPrice - DiscountAmount),
    TotalDiscount AS (DiscountAmount),
    
    -- Metadatos
    CreatedDate DATETIME2 DEFAULT GETDATE(),
    ModifiedDate DATETIME2 DEFAULT GETDATE(),
    
    -- Constraints
    CONSTRAINT FK_FactSales_DimTime FOREIGN KEY (TimeKey) REFERENCES DimTime(TimeKey),
    CONSTRAINT FK_FactSales_DimProduct FOREIGN KEY (ProductKey) REFERENCES DimProduct(ProductKey),
    CONSTRAINT FK_FactSales_DimGeography FOREIGN KEY (GeographyKey) REFERENCES DimGeography(GeographyKey),
    CONSTRAINT FK_FactSales_DimSalesOffice FOREIGN KEY (SalesOfficeKey) REFERENCES DimSalesOffice(SalesOfficeKey),
    CONSTRAINT FK_FactSales_DimJunkPromotion FOREIGN KEY (JunkPromotionKey) REFERENCES DimJunkPromotion(JunkPromotionKey)
);

-- Índices para optimizar consultas
CREATE INDEX IX_FactSales_TimeKey ON FactSales(TimeKey);
CREATE INDEX IX_FactSales_ProductKey ON FactSales(ProductKey);
CREATE INDEX IX_FactSales_GeographyKey ON FactSales(GeographyKey);
CREATE INDEX IX_FactSales_OrderNumber ON FactSales(OrderNumber);
CREATE INDEX IX_FactSales_OrderDate ON FactSales(OrderDate);


DROP VIEW IF EXISTS vw_TopProductsByRegion;
DROP VIEW IF EXISTS vw_SalesByYearCategory;
DROP VIEW IF EXISTS vw_DimensionSummary;
GO

-- Eliminar procedimientos
DROP PROCEDURE IF EXISTS sp_MasterETL;
DROP PROCEDURE IF EXISTS sp_LoadFactSales;
DROP PROCEDURE IF EXISTS sp_LoadDimJunkPromotion;
DROP PROCEDURE IF EXISTS sp_LoadDimSalesOffice;
DROP PROCEDURE IF EXISTS sp_LoadDimGeography;
DROP PROCEDURE IF EXISTS sp_LoadDimProduct;
DROP PROCEDURE IF EXISTS sp_LoadDimTime;
GO

IF EXISTS (SELECT * FROM sys.objects WHERE type = 'P' AND name = 'sp_LoadDimProduct')
DROP PROCEDURE sp_LoadDimProduct;
GO

CREATE PROCEDURE sp_LoadDimTime
    @StartDate DATE = '2019-01-01',
    @EndDate DATE = '2025-12-31'
AS
BEGIN
    SET NOCOUNT ON;
    
    DECLARE @CurrentDate DATE = @StartDate;
    
    WHILE @CurrentDate <= @EndDate
    BEGIN
        -- Verificar si la fecha ya existe
        IF NOT EXISTS (SELECT 1 FROM DimTime WHERE Date = @CurrentDate)
        BEGIN
            INSERT INTO DimTime (
                Date, Year, Quarter, QuarterName, Month, MonthName, MonthNameShort,
                WeekOfYear, DayOfMonth, DayOfYear, DayOfWeek, DayName, DayNameShort,
                IsWeekend, IsHoliday, FiscalYear, FiscalQuarter
            )
            VALUES (
                @CurrentDate,
                YEAR(@CurrentDate),
                DATEPART(QUARTER, @CurrentDate),
                'Q' + CAST(DATEPART(QUARTER, @CurrentDate) AS VARCHAR(1)),
                MONTH(@CurrentDate),
                DATENAME(MONTH, @CurrentDate),
                LEFT(DATENAME(MONTH, @CurrentDate), 3),
                DATEPART(WEEK, @CurrentDate),
                DAY(@CurrentDate),
                DATEPART(DAYOFYEAR, @CurrentDate),
                DATEPART(WEEKDAY, @CurrentDate),
                DATENAME(WEEKDAY, @CurrentDate),
                LEFT(DATENAME(WEEKDAY, @CurrentDate), 3),
                CASE WHEN DATEPART(WEEKDAY, @CurrentDate) IN (1,7) THEN 1 ELSE 0 END,
                0, -- Por simplicidad, no calculamos holidays específicos
                CASE WHEN MONTH(@CurrentDate) >= 7 THEN YEAR(@CurrentDate) + 1 ELSE YEAR(@CurrentDate) END,
                CASE WHEN MONTH(@CurrentDate) IN (7,8,9) THEN 1
                     WHEN MONTH(@CurrentDate) IN (10,11,12) THEN 2
                     WHEN MONTH(@CurrentDate) IN (1,2,3) THEN 3
                     ELSE 4 END
            );
        END
        
        SET @CurrentDate = DATEADD(DAY, 1, @CurrentDate);
    END
END;
GO

-- =====================================================
-- PROCEDIMIENTO ETL - DIMENSIÓN PRODUCTO (SCD2)
-- =====================================================
CREATE PROCEDURE sp_LoadDimProduct
AS
BEGIN
    SET NOCOUNT ON;
    
    -- 1. Declarar variables
    DECLARE @CurrentDate DATETIME2 = GETDATE();
    DECLARE @SourceCollation NVARCHAR(100) = 'SQL_Latin1_General_CP1_CI_AS';
    DECLARE @TargetCollation NVARCHAR(100) = 'Modern_Spanish_CI_AS';
    
    -- 2. Crear tabla temporal con collation de origen
    CREATE TABLE #TempProduct (
        ProductID INT,
        ProductSKU VARCHAR(50) COLLATE SQL_Latin1_General_CP1_CI_AS,
        ProductName VARCHAR(255) COLLATE SQL_Latin1_General_CP1_CI_AS,
        ProductCategory VARCHAR(100) COLLATE SQL_Latin1_General_CP1_CI_AS,
        ItemGroup VARCHAR(100) COLLATE SQL_Latin1_General_CP1_CI_AS,
        KitType VARCHAR(50) COLLATE SQL_Latin1_General_CP1_CI_AS,
        Channels VARCHAR(100) COLLATE SQL_Latin1_General_CP1_CI_AS,
        Demographic VARCHAR(100) COLLATE SQL_Latin1_General_CP1_CI_AS,
        RetailPrice DECIMAL(10,2)
    );
    
    -- 3. Cargar datos desde origen
    INSERT INTO #TempProduct
    SELECT 
        ProductID, 
        ISNULL(ProductSKU, ''),
        ISNULL(ProductName, ''),
        ISNULL(ProductCategory, ''),
        ISNULL(ItemGroup, ''), 
        ISNULL(KitType, ''),
        ISNULL(Channels, ''),
        ISNULL(Demographic, ''),
        RetailPrice
    FROM [TailspinToys2020-US].[dbo].[Product];
    
    -- 4. Actualizar registros existentes (SCD2)
    UPDATE dp 
    SET ExpiryDate = @CurrentDate,
        IsCurrent = 0,
        ModifiedDate = @CurrentDate
    FROM DimProduct dp
    INNER JOIN #TempProduct tp ON dp.ProductID = tp.ProductID
    WHERE dp.IsCurrent = 1
    AND (
        dp.ProductSKU COLLATE SQL_Latin1_General_CP1_CI_AS != tp.ProductSKU OR
        dp.ProductName COLLATE SQL_Latin1_General_CP1_CI_AS != tp.ProductName OR
        dp.ProductCategory COLLATE SQL_Latin1_General_CP1_CI_AS != tp.ProductCategory OR
        ISNULL(dp.ItemGroup COLLATE SQL_Latin1_General_CP1_CI_AS, '') != ISNULL(tp.ItemGroup, '') OR
        ISNULL(dp.KitType COLLATE SQL_Latin1_General_CP1_CI_AS, '') != ISNULL(tp.KitType, '') OR
        ISNULL(dp.Channels COLLATE SQL_Latin1_General_CP1_CI_AS, '') != ISNULL(tp.Channels, '') OR
        ISNULL(dp.Demographic COLLATE SQL_Latin1_General_CP1_CI_AS, '') != ISNULL(tp.Demographic, '') OR
        ISNULL(dp.RetailPrice, 0) != ISNULL(tp.RetailPrice, 0)
    );
    
    -- 5. Insertar nuevos registros (convertir collation al insertar)
    INSERT INTO DimProduct (
        ProductID, ProductSKU, ProductName, ProductCategory, ItemGroup,
        KitType, Channels, Demographic, RetailPrice, EffectiveDate, IsCurrent
    )
    SELECT 
        tp.ProductID, 
        tp.ProductSKU COLLATE Modern_Spanish_CI_AS, 
        tp.ProductName COLLATE Modern_Spanish_CI_AS, 
        tp.ProductCategory COLLATE Modern_Spanish_CI_AS, 
        tp.ItemGroup COLLATE Modern_Spanish_CI_AS,
        tp.KitType COLLATE Modern_Spanish_CI_AS, 
        tp.Channels COLLATE Modern_Spanish_CI_AS, 
        tp.Demographic COLLATE Modern_Spanish_CI_AS, 
        tp.RetailPrice, 
        @CurrentDate, 
        1
    FROM #TempProduct tp
    LEFT JOIN DimProduct dp ON tp.ProductID = dp.ProductID AND dp.IsCurrent = 1
    WHERE dp.ProductID IS NULL;
    
    DROP TABLE #TempProduct;
END;
GO

-- =====================================================
-- PROCEDIMIENTO ETL - DIMENSIÓN GEOGRAFÍA (SCD2)
-- =====================================================

CREATE PROCEDURE sp_LoadDimGeography
AS
BEGIN
    SET NOCOUNT ON;
    
    DECLARE @CurrentDate DATETIME2 = GETDATE();
    
    CREATE TABLE #TempGeography (
        StateID INT,
        StateCode VARCHAR(10),
        StateName VARCHAR(100),
        TimeZone VARCHAR(50),
        RegionID INT,
        RegionName VARCHAR(100)
    );
    
    -- Cargar datos combinando State y Region con COLLATE (solo campos de texto)
    INSERT INTO #TempGeography
    SELECT s.StateID, 
           ISNULL(s.StateCode, '') COLLATE SQL_Latin1_General_CP1_CI_AS,
           ISNULL(s.StateName, '') COLLATE SQL_Latin1_General_CP1_CI_AS,
           ISNULL(s.TimeZone, '') COLLATE SQL_Latin1_General_CP1_CI_AS, 
           r.RegionID, 
           ISNULL(r.RegionName, '') COLLATE SQL_Latin1_General_CP1_CI_AS
    FROM [TailspinToys2020-US].[dbo].[State] s
    INNER JOIN [TailspinToys2020-US].[dbo].[Region] r ON s.RegionID = r.RegionID;
    
    -- Procesar cambios SCD2
    UPDATE dg 
    SET ExpiryDate = @CurrentDate,
        IsCurrent = 0,
        ModifiedDate = @CurrentDate
    FROM DimGeography dg
    INNER JOIN #TempGeography tg ON dg.StateID = tg.StateID
    WHERE dg.IsCurrent = 1
    AND (dg.StateCode != tg.StateCode OR
         dg.StateName != tg.StateName OR
         ISNULL(dg.TimeZone, '') != ISNULL(tg.TimeZone, '') OR
         dg.RegionID != tg.RegionID OR
         dg.RegionName != tg.RegionName);
    
    INSERT INTO DimGeography (
        StateID, StateCode, StateName, TimeZone, RegionID, RegionName,
        EffectiveDate, IsCurrent
    )
    SELECT tg.StateID, tg.StateCode, tg.StateName, tg.TimeZone, 
           tg.RegionID, tg.RegionName, @CurrentDate, 1
    FROM #TempGeography tg
    LEFT JOIN DimGeography dg ON tg.StateID = dg.StateID AND dg.IsCurrent = 1
    WHERE dg.StateID IS NULL;
    
    DROP TABLE #TempGeography;
END;
GO

-- =====================================================
-- PROCEDIMIENTO ETL - DIMENSIÓN OFICINA DE VENTAS (SCD2)
-- =====================================================

CREATE PROCEDURE sp_LoadDimSalesOffice
AS
BEGIN
    SET NOCOUNT ON;
    
    DECLARE @CurrentDate DATETIME2 = GETDATE();
    
    CREATE TABLE #TempSalesOffice (
        SalesOfficeID INT,
        AddressLine1 VARCHAR(255),
        AddressLine2 VARCHAR(255),
        City VARCHAR(100),
        StateID INT,
        PostalCode VARCHAR(20),
        Telephone VARCHAR(30),
        Facsimile VARCHAR(30),
        Email VARCHAR(100)
    );
    
    INSERT INTO #TempSalesOffice
    SELECT SalesOfficeID, 
           ISNULL(AddressLine1, '') COLLATE SQL_Latin1_General_CP1_CI_AS,
           ISNULL(AddressLine2, '') COLLATE SQL_Latin1_General_CP1_CI_AS,
           ISNULL(City, '') COLLATE SQL_Latin1_General_CP1_CI_AS,
           StateID,
           ISNULL(PostalCode, '') COLLATE SQL_Latin1_General_CP1_CI_AS,
           ISNULL(Telephone, '') COLLATE SQL_Latin1_General_CP1_CI_AS,
           ISNULL(Facsimile, '') COLLATE SQL_Latin1_General_CP1_CI_AS,
           ISNULL(Email, '') COLLATE SQL_Latin1_General_CP1_CI_AS
    FROM [TailspinToys2020-US].[dbo].[SalesOffice];
    
    -- Procesar cambios SCD2
    UPDATE dso 
    SET ExpiryDate = @CurrentDate,
        IsCurrent = 0,
        ModifiedDate = @CurrentDate
    FROM DimSalesOffice dso
    INNER JOIN #TempSalesOffice tso ON dso.SalesOfficeID = tso.SalesOfficeID
    WHERE dso.IsCurrent = 1
    AND (ISNULL(dso.AddressLine1, '') != ISNULL(tso.AddressLine1, '') OR
         ISNULL(dso.AddressLine2, '') != ISNULL(tso.AddressLine2, '') OR
         ISNULL(dso.City, '') != ISNULL(tso.City, '') OR
         ISNULL(dso.StateID, 0) != ISNULL(tso.StateID, 0) OR
         ISNULL(dso.PostalCode, '') != ISNULL(tso.PostalCode, '') OR
         ISNULL(dso.Telephone, '') != ISNULL(tso.Telephone, '') OR
         ISNULL(dso.Facsimile, '') != ISNULL(tso.Facsimile, '') OR
         ISNULL(dso.Email, '') != ISNULL(tso.Email, ''));
    
    INSERT INTO DimSalesOffice (
        SalesOfficeID, AddressLine1, AddressLine2, City, StateID,
        PostalCode, Telephone, Facsimile, Email, EffectiveDate, IsCurrent
    )
    SELECT tso.SalesOfficeID, tso.AddressLine1, tso.AddressLine2, tso.City, tso.StateID,
           tso.PostalCode, tso.Telephone, tso.Facsimile, tso.Email, @CurrentDate, 1
    FROM #TempSalesOffice tso
    LEFT JOIN DimSalesOffice dso ON tso.SalesOfficeID = dso.SalesOfficeID AND dso.IsCurrent = 1
    WHERE dso.SalesOfficeID IS NULL;
    
    DROP TABLE #TempSalesOffice;
END;
GO

-- =====================================================
-- PROCEDIMIENTO ETL - DIMENSIÓN BASURA PROMOCIONES (CORREGIDO)
-- =====================================================

CREATE PROCEDURE sp_LoadDimJunkPromotion
AS
BEGIN
    SET NOCOUNT ON;
    
    DECLARE @CurrentDate DATETIME2 = GETDATE();
    
    -- Insertar registro por defecto para casos sin promoción
    IF NOT EXISTS (SELECT 1 FROM DimJunkPromotion WHERE PromotionCode = 'NO_PROMOTION')
    BEGIN
        INSERT INTO DimJunkPromotion (PromotionCode, PromotionDescription, HasDiscount, DiscountType, EffectiveDate, IsCurrent)
        VALUES ('NO_PROMOTION', 'No Promotion Applied', 0, 'NONE', @CurrentDate, 1);
    END
    
    -- Cargar promociones únicas desde Sales con COLLATE para evitar conflictos (solo campos de texto)
    INSERT INTO DimJunkPromotion (PromotionCode, PromotionDescription, HasDiscount, DiscountType, EffectiveDate, IsCurrent)
    SELECT DISTINCT 
        ISNULL(ISNULL(PromotionCode, '') COLLATE SQL_Latin1_General_CP1_CI_AS, 'NO_PROMOTION') as PromotionCode,
        CASE 
            WHEN PromotionCode IS NULL OR LTRIM(RTRIM(PromotionCode)) = '' THEN 'No Promotion Applied'
            ELSE 'Promotion: ' + ISNULL(PromotionCode, '') COLLATE SQL_Latin1_General_CP1_CI_AS
        END as PromotionDescription,
        CASE WHEN ISNULL(DiscountAmount, 0) > 0 THEN 1 ELSE 0 END as HasDiscount,
        CASE 
            WHEN ISNULL(DiscountAmount, 0) > 0 THEN 'DISCOUNT'
            ELSE 'NO_DISCOUNT'
        END as DiscountType,
        @CurrentDate,
        1
    FROM [TailspinToys2020-US].[dbo].[Sales] s
    WHERE NOT EXISTS (
        SELECT 1 FROM DimJunkPromotion djp 
        WHERE djp.PromotionCode = ISNULL(ISNULL(s.PromotionCode, '') COLLATE SQL_Latin1_General_CP1_CI_AS, 'NO_PROMOTION')
        AND djp.IsCurrent = 1
    );
END;
GO

-- =====================================================
-- PROCEDIMIENTO ETL - TABLA DE HECHOS (CORREGIDO)
-- =====================================================
CREATE PROCEDURE sp_LoadFactSales
AS
BEGIN
    SET NOCOUNT ON;
    
    -- 1. Truncar tabla de hechos para carga inicial
    TRUNCATE TABLE FactSales;
    
    -- 2. Insertar datos con manejo seguro de oficinas de ventas
    INSERT INTO FactSales (
        TimeKey, 
        ProductKey, 
        GeographyKey, 
        SalesOfficeKey, 
        JunkPromotionKey,
        OrderNumber, 
        OrderDate, 
        ShipDate, 
        Quantity, 
        UnitPrice, 
        DiscountAmount
    )
    SELECT 
        dt.TimeKey,
        dp.ProductKey,
        dg.GeographyKey,
        -- Solución: Usar NULL si no hay relación y permitir NULL en la tabla
        NULLIF((
            SELECT TOP 1 SalesOfficeKey 
            FROM DimSalesOffice 
            WHERE SalesOfficeID = (
                SELECT TOP 1 so.SalesOfficeID 
                FROM [TailspinToys2020-US].[dbo].[SalesOffice] so
                WHERE so.StateID = s.CustomerStateID
                ORDER BY SalesOfficeID
            )
            AND IsCurrent = 1
        ), 0) AS SalesOfficeKey,
        djp.JunkPromotionKey,
        s.OrderNumber,
        s.OrderDate,
        s.ShipDate,
        s.Quantity,
        s.UnitPrice,
        ISNULL(s.DiscountAmount, 0)
    FROM [TailspinToys2020-US].[dbo].[Sales] s
    INNER JOIN DimTime dt ON s.OrderDate = dt.Date
    INNER JOIN DimProduct dp ON s.ProductID = dp.ProductID AND dp.IsCurrent = 1
    INNER JOIN DimGeography dg ON s.CustomerStateID = dg.StateID AND dg.IsCurrent = 1
INNER JOIN DimJunkPromotion djp ON 
    ISNULL(s.PromotionCode COLLATE Modern_Spanish_CI_AS, 'NO_PROMOTION') = djp.PromotionCode 
    AND djp.IsCurrent = 1

    
    -- 3. Actualizar estadísticas
    UPDATE STATISTICS FactSales;
    
    -- 4. Reportar registros sin oficina de ventas (opcional)
    DECLARE @MissingOffices INT = (SELECT COUNT(*) FROM FactSales WHERE SalesOfficeKey IS NULL);
    PRINT 'Registros insertados: ' + CAST(@@ROWCOUNT AS VARCHAR);
    PRINT 'Registros sin oficina de ventas: ' + CAST(@MissingOffices AS VARCHAR);
END;
GO

-- =====================================================
-- PROCEDIMIENTO ORQUESTADOR MAESTRO (RECREADO)
-- =====================================================

CREATE PROCEDURE sp_MasterETL
AS
BEGIN
    SET NOCOUNT ON;
    
    DECLARE @StartTime DATETIME2 = GETDATE();
    DECLARE @StepName VARCHAR(100);
    DECLARE @ErrorMessage NVARCHAR(4000);
    
    BEGIN TRY
        PRINT 'Iniciando ETL Master para TailSpinToys DW - ' + CONVERT(VARCHAR, @StartTime);
        
        -- Paso 1: Cargar Dimensión Tiempo
        SET @StepName = 'Dimensión Tiempo';
        PRINT CONVERT(VARCHAR, GETDATE()) + ' - Cargando ' + @StepName;
        EXEC sp_LoadDimTime;
        PRINT CONVERT(VARCHAR, GETDATE()) + ' - Completado: ' + @StepName;
        
        -- Paso 2: Cargar Dimensión Producto
        SET @StepName = 'Dimensión Producto';
        PRINT CONVERT(VARCHAR, GETDATE()) + ' - Cargando ' + @StepName;
        EXEC sp_LoadDimProduct;
        PRINT CONVERT(VARCHAR, GETDATE()) + ' - Completado: ' + @StepName;
        
        -- Paso 3: Cargar Dimensión Geografía
        SET @StepName = 'Dimensión Geografía';
        PRINT CONVERT(VARCHAR, GETDATE()) + ' - Cargando ' + @StepName;
        EXEC sp_LoadDimGeography;
        PRINT CONVERT(VARCHAR, GETDATE()) + ' - Completado: ' + @StepName;
        
        -- Paso 4: Cargar Dimensión Oficina de Ventas
        SET @StepName = 'Dimensión Oficina de Ventas';
        PRINT CONVERT(VARCHAR, GETDATE()) + ' - Cargando ' + @StepName;
        EXEC sp_LoadDimSalesOffice;
        PRINT CONVERT(VARCHAR, GETDATE()) + ' - Completado: ' + @StepName;
        
        -- Paso 5: Cargar Dimensión Basura Promociones
        SET @StepName = 'Dimensión Basura Promociones';
        PRINT CONVERT(VARCHAR, GETDATE()) + ' - Cargando ' + @StepName;
        EXEC sp_LoadDimJunkPromotion;
        PRINT CONVERT(VARCHAR, GETDATE()) + ' - Completado: ' + @StepName;
        
        -- Paso 6: Cargar Tabla de Hechos
        SET @StepName = 'Tabla de Hechos Ventas';
        PRINT CONVERT(VARCHAR, GETDATE()) + ' - Cargando ' + @StepName;
        EXEC sp_LoadFactSales;
        PRINT CONVERT(VARCHAR, GETDATE()) + ' - Completado: ' + @StepName;
        
        PRINT 'ETL Master completado exitosamente - Duración: ' + 
              CONVERT(VARCHAR, DATEDIFF(SECOND, @StartTime, GETDATE())) + ' segundos';
        
    END TRY
    BEGIN CATCH
        SET @ErrorMessage = 'Error en paso: ' + @StepName + ' - ' + ERROR_MESSAGE();
        PRINT @ErrorMessage;
        THROW;
    END CATCH
END;
GO

-- =====================================================
-- RECREAR VISTAS DE ANÁLISIS
-- =====================================================

-- Consulta para verificar carga de dimensiones
CREATE VIEW vw_DimensionSummary AS
SELECT 
    'DimTime' as Dimension, COUNT(*) as RecordCount FROM DimTime
UNION ALL
SELECT 
    'DimProduct' as Dimension, COUNT(*) as RecordCount FROM DimProduct
UNION ALL
SELECT 
    'DimGeography' as Dimension, COUNT(*) as RecordCount FROM DimGeography
UNION ALL
SELECT 
    'DimSalesOffice' as Dimension, COUNT(*) as RecordCount FROM DimSalesOffice
UNION ALL
SELECT 
    'DimJunkPromotion' as Dimension, COUNT(*) as RecordCount FROM DimJunkPromotion
UNION ALL
SELECT 
    'FactSales' as Dimension, COUNT(*) as RecordCount FROM FactSales;
GO

-- Consulta analítica: Ventas por año y categoría
CREATE VIEW vw_SalesByYearCategory AS
SELECT 
    dt.Year,
    dp.ProductCategory,
    COUNT(*) as TransactionCount,
    SUM(fs.Quantity) as TotalQuantity,
    SUM(fs.Quantity * fs.UnitPrice) as GrossSales,
    SUM(fs.Quantity * fs.UnitPrice - fs.DiscountAmount) as NetSales,
    AVG(fs.UnitPrice) as AvgUnitPrice
FROM FactSales fs
INNER JOIN DimTime dt ON fs.TimeKey = dt.TimeKey
INNER JOIN DimProduct dp ON fs.ProductKey = dp.ProductKey
GROUP BY dt.Year, dp.ProductCategory;
GO

-- Consulta analítica: Top productos por región
CREATE VIEW vw_TopProductsByRegion AS
SELECT 
    dg.RegionName,
    dp.ProductName,
    SUM(fs.Quantity) as TotalQuantitySold,
    SUM(fs.Quantity * fs.UnitPrice - fs.DiscountAmount) as NetSales,
    RANK() OVER (PARTITION BY dg.RegionName ORDER BY SUM(fs.Quantity * fs.UnitPrice - fs.DiscountAmount) DESC) as SalesRank
FROM FactSales fs
INNER JOIN DimProduct dp ON fs.ProductKey = dp.ProductKey
INNER JOIN DimGeography dg ON fs.GeographyKey = dg.GeographyKey
GROUP BY dg.RegionName, dp.ProductName;
GO

-- El script ya no debería dar errores de collation
USE TailSpinToys_DW;
GO

-- Después de ejecutar el script de corrección, ejecuta:
EXEC sp_MasterETL;
GO

-- Verificar resultados
SELECT * FROM vw_DimensionSummary;
GO