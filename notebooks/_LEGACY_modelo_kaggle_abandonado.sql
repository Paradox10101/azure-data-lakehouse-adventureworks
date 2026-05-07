-- =====================================================
-- ⚠️  ARCHIVO LEGACY - NO USAR EN PIPELINE FINAL
-- =====================================================
-- Este modelo dimensional corresponde al PLAN ORIGINAL del proyecto
-- (Dashboard de Redes Sociales basado en datasets de Kaggle:
-- marketing_campaign_dataset.csv + synthetic_social_media_engagement.csv).
--
-- Durante el desarrollo, el equipo PIVOTÓ a usar la base relacional
-- AdventureWorks2014 sobre SQL Server local para poder demostrar joins
-- entre tablas de un OLTP real (en lugar de archivos CSV planos).
--
-- El modelo dimensional REAL del proyecto está implementado directamente en notebooks:
--   - createTablas.ipynb       (DDL completo de schemas y tablas Bronze/Silver/Gold)
--   - carga_analytics.ipynb    (implementación PySpark del fact + dims sobre Delta Lake)
--   - MODELO_DATOS.html        (visualización del modelo dimensional final)
--
-- Este archivo se conserva como EVIDENCIA HISTÓRICA del scope original.
-- =====================================================
-- PROYECTO ORIGINAL (ABANDONADO): Modelo Dimensional Redes Sociales
-- =====================================================

-- =====================================================
-- DIMENSION TABLES
-- =====================================================

-- Dimension: Fecha (compartida por ambos facts)
CREATE TABLE dim_date (
    date_key INT PRIMARY KEY,              -- formato YYYYMMDD
    fecha DATE NOT NULL,
    anio INT,
    mes INT,
    dia INT,
    trimestre INT,
    nombre_mes NVARCHAR(20),
    nombre_dia NVARCHAR(20)
);

-- Dimension: Ubicacion
CREATE TABLE dim_location (
    location_key INT IDENTITY(1,1) PRIMARY KEY,
    location_name NVARCHAR(100) NOT NULL
);

-- Dimension: Empresa
CREATE TABLE dim_company (
    company_key INT IDENTITY(1,1) PRIMARY KEY,
    company_name NVARCHAR(100) NOT NULL
);

-- Dimension: Tipo de Campana
CREATE TABLE dim_campaign_type (
    campaign_type_key INT IDENTITY(1,1) PRIMARY KEY,
    campaign_type NVARCHAR(50) NOT NULL
);

-- Dimension: Audiencia Objetivo
CREATE TABLE dim_audience (
    audience_key INT IDENTITY(1,1) PRIMARY KEY,
    target_audience NVARCHAR(100) NOT NULL
);

-- Dimension: Canal
CREATE TABLE dim_channel (
    channel_key INT IDENTITY(1,1) PRIMARY KEY,
    channel_name NVARCHAR(100) NOT NULL
);

-- Dimension: Segmento de Cliente
CREATE TABLE dim_customer_segment (
    segment_key INT IDENTITY(1,1) PRIMARY KEY,
    segment_name NVARCHAR(100) NOT NULL
);

-- Dimension: Usuario de Red Social
CREATE TABLE dim_user (
    user_key NVARCHAR(36) PRIMARY KEY,     -- user_id del dataset (UUID)
    user_name NVARCHAR(100),
    user_gender NVARCHAR(20),
    user_age INT,
    followers_count INT,
    following_count INT,
    account_creation_date DATE,
    is_verified BIT,
    location NVARCHAR(100)
);

-- Dimension: Tema de Publicacion
CREATE TABLE dim_topic (
    topic_key INT IDENTITY(1,1) PRIMARY KEY,
    topic_name NVARCHAR(100) NOT NULL
);

-- Dimension: Dispositivo
CREATE TABLE dim_device (
    device_key INT IDENTITY(1,1) PRIMARY KEY,
    device_name NVARCHAR(50) NOT NULL
);

-- =====================================================
-- FACT TABLES
-- =====================================================

-- Fact: Campanas de Marketing (Dataset 1 - 200K filas)
CREATE TABLE fact_campaigns (
    campaign_id INT PRIMARY KEY,           -- Campaign_ID del CSV (ya viene numerico)
    date_key INT NOT NULL,
    company_key INT NOT NULL,
    campaign_type_key INT NOT NULL,
    audience_key INT NOT NULL,
    channel_key INT NOT NULL,
    segment_key INT NOT NULL,
    location_key INT NOT NULL,
    language NVARCHAR(20),
    duration_days INT,
    clicks INT,
    impressions INT,
    engagement_score DECIMAL(5,2),
    conversion_rate DECIMAL(5,4),
    acquisition_cost DECIMAL(12,2),
    roi DECIMAL(10,4),
    FOREIGN KEY (date_key) REFERENCES dim_date(date_key),
    FOREIGN KEY (company_key) REFERENCES dim_company(company_key),
    FOREIGN KEY (campaign_type_key) REFERENCES dim_campaign_type(campaign_type_key),
    FOREIGN KEY (audience_key) REFERENCES dim_audience(audience_key),
    FOREIGN KEY (channel_key) REFERENCES dim_channel(channel_key),
    FOREIGN KEY (segment_key) REFERENCES dim_customer_segment(segment_key),
    FOREIGN KEY (location_key) REFERENCES dim_location(location_key)
);

-- Fact: Posts de Redes Sociales (Dataset 2 - 20K filas)
CREATE TABLE fact_posts (
    post_id NVARCHAR(36) PRIMARY KEY,      -- post_id del CSV (UUID)
    date_key INT NOT NULL,
    user_key NVARCHAR(36) NOT NULL,        -- FK a dim_user (UUID)
    topic_key INT NOT NULL,
    device_key INT NOT NULL,
    language NVARCHAR(20),
    content_length INT,
    has_media BIT,
    likes INT,
    comments INT,
    shares INT,
    engagement_rate DECIMAL(10,6),
    FOREIGN KEY (date_key) REFERENCES dim_date(date_key),
    FOREIGN KEY (user_key) REFERENCES dim_user(user_key),
    FOREIGN KEY (topic_key) REFERENCES dim_topic(topic_key),
    FOREIGN KEY (device_key) REFERENCES dim_device(device_key)
);

-- =====================================================
-- INDICES para rendimiento en PowerBI
-- =====================================================
CREATE INDEX idx_fact_campaigns_date ON fact_campaigns(date_key);
CREATE INDEX idx_fact_campaigns_company ON fact_campaigns(company_key);
CREATE INDEX idx_fact_campaigns_type ON fact_campaigns(campaign_type_key);
CREATE INDEX idx_fact_posts_date ON fact_posts(date_key);
CREATE INDEX idx_fact_posts_user ON fact_posts(user_key);
CREATE INDEX idx_fact_posts_topic ON fact_posts(topic_key);
