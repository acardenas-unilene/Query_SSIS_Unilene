
USE [LH_PROCESOS_UNILENE]
GO

IF OBJECT_ID(N'[dbo].[ControlProcesamiento]', N'U') IS NOT NULL
DROP TABLE  [dbo].[ControlProcesamiento]
GO

CREATE TABLE [dbo].[ControlProcesamiento](
	[IdControlProcesamiento] [bigint] IDENTITY(1,1) NOT NULL,
	[IdProceso] [int] NOT NULL,
	[FechaProcesamiento] [datetime] NOT NULL,
	FechaInicioData datetime not null,
	fechaFinData datetime not null,
	[Nodo] [varchar](50) NOT NULL,
	[PasoExcepcion] [varchar](50),
	[MensajeExcepcion] [varchar](max),
 CONSTRAINT [PK_ControlProcesamiento] PRIMARY KEY CLUSTERED 
(
	[IdControlProcesamiento] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]
GO

ALTER TABLE [dbo].[ControlProcesamiento] ADD  CONSTRAINT [DF_ControlProcesamiento_FechaProcesamiento]  DEFAULT (getdate()) FOR [FechaProcesamiento]
GO


exec seguridad_establecerAuditoria_pa 'dbo.ControlProcesamiento'
go 

IF OBJECT_ID(N'[dbo].[ProcesoNTCSE]', N'U') IS NOT NULL
DROP TABLE  [dbo].[ProcesoNTCSE]
GO

CREATE TABLE [dbo].[ProcesoNTCSE](
	[IdProceso] [int] NOT NULL,
	[NombreProceso] varchar(100),
	[FechaUltEjecucion] [datetime] NOT NULL,
	IdEstado smallint not null,
	Frecuencia varchar(20) not null,
	AplicaRangoDias smallint not null default(0),
	DiaInicio smallint null,
	DiaFin smallint null,
	[PasoExcepcion] [varchar](50),
	[UltMensajeExcepcion] [varchar](max)
 CONSTRAINT [PK_ProcesoNTCSE] PRIMARY KEY CLUSTERED 
(
	[IdProceso] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON,
OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]
GO

exec seguridad_establecerAuditoria_pa 'dbo.ProcesoNTCSE'
go

/*insert into [dbo].[ProcesoNTCSE]
(Idproceso, nombreproceso, fechaUltEjecucion, IdEstado, Frecuencia, AplicaRangoDias, DiaInicio, DiaFin)
values 
(1,	'ETL 1 Tablas Maestros'							,			'2023-10-01 00:00:00',	5,	'Diario',		0,	null,	null),
(2,	'ETL 2 Tablas ArbolElectrico Maestros NTCSE',				'2023-10-01 00:00:00',	5,	'Diario',		0,	null,	null),
(3,	'ETL 3 Tablas NroServicio y Contrato - Energia',			'2023-10-01 00:00:00',	5,	'Diario',		0,	null,	null),
(4,	'ETL 4 Tablas Atenciones',								'2023-10-01 00:00:00',	5,	'Diario',		0,	null,	null),
(5,	'ETL 5 Tablas Interrupciones',								'2023-10-01 00:00:00',	5,	'Diario',		0,	null,	null),
(6,	'ETL 6 Tablas Compensacion Ley',					'2023-10-01 00:00:00',	5,	'Mensual',		1,	20,	25),
(7,	'ETL 7 Tablas Compensacion Norma',							'2023-10-01 00:00:00',	5,	'Semestral',	1,	20, 25),
(8,	'ETL 8 Tablas NroServicioHistoricoFacturación',				'2023-10-01 00:00:00',	5,	'Diario',		0,	null, null)

---IdEstado 21 en Proceso, 174 Ejecutado, 169 Fallado*/

