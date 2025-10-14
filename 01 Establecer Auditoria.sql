use LH_PROCESOS_UNILENE
go

CREATE OR ALTER PROCEDURE [dbo].[Seguridad_EstablecerTrigger_pa]  
( @Tabla  VARCHAR(128) = ''  
, @Migracion SMALLINT = 0  
)  
  
AS  
  
SET NOCOUNT ON  
  
-----------------------------------------------  
--> Validar que el parámetro no esté vacío.  
-----------------------------------------------    
IF LEN(@Tabla) = 0  
 GOTO FaltaNombreTabla  
  
-----------------------------------------------  
--> Obtener Esquema y Nombre de Tabla Solo.  
-----------------------------------------------  
DECLARE @esquema VARCHAR(16)  
 , @nombretabla VARCHAR(64)  
  
SELECT @esquema = CASE WHEN @Tabla IS NULL OR CHARINDEX( '.', @Tabla ) = 0 THEN 'DBO'  
     ELSE SUBSTRING( @Tabla, 1, CHARINDEX( '.', @Tabla ) - 1 )  
    END  
 , @nombreTabla = CASE WHEN @Tabla IS NULL OR CHARINDEX( '.', @Tabla ) = 0 THEN @Tabla  
     ELSE SUBSTRING( @Tabla, CHARINDEX( '.', @Tabla ) + 1, LEN( @Tabla ) )  
    END  
  
-----------------------------------------------  
--> Validar que tabla exista en el catálogo.  
-----------------------------------------------  
IF NOT EXISTS(SELECT * FROM INFORMATION_SCHEMA.TABLES t  
   WHERE t.table_name = @nombreTabla  
    AND t.table_schema = @esquema  
    AND t.table_type = 'BASE TABLE')  
 GOTO NoExisteTabla  
  
--> Verificar si la tabla tiene PRIMARY KEY     
--> para poder crear el TRIGGER.    
DECLARE @columnaskey VARCHAR(512)  
SELECT @columnaskey = ''  
  
SELECT @columnaskey = @columnaskey  
    + ' AND '  
    + 'ca.'  
    + sc.name  
    + ' = inserted.'  
    + sc.name  
FROM sys.Indexes si  
INNER JOIN sys.index_columns sic  
 ON si.object_id = sic.object_id  
  AND si.index_id = sic.index_id  
INNER JOIN sys.sysColumns sc  
 ON sic.object_id = sc.id  
  AND sic.column_id = sc.colid  
WHERE si.object_id = object_id(@Tabla)  
 AND si.is_primary_key = 1  
ORDER BY sic.index_column_id  
  
-------------------------------  
--> Validar que tenga PK.  
-------------------------------  
IF LEN(@columnaskey) = 0  
 GOTO NoTienePK  
  
SET @columnaskey = SUBSTRING( @columnaskey, 5, LEN( @columnaskey ) )  
  
-------------------------------------  
--> Crear Cadena que contiene Trigger  
-------------------------------------  
DECLARE @EliminarTrigger VARCHAR(4000)  
DECLARE @CommandTrigger VARCHAR(4000)  
  
SELECT @CommandTrigger = ''  
 , @EliminarTrigger = ''  
  
----------------------------------  
--> Eliminar Trigger si existe.  
----------------------------------  
IF EXISTS (SELECT * FROM sys.triggers WHERE object_id = OBJECT_ID(@esquema + '.upd_' + @nombreTabla))  
 EXECUTE( 'DROP TRIGGER ' + @esquema + '.upd_' + @nombreTabla)  
  
-------------------------------------  
--> Crear Comando para crear trigger.  
-------------------------------------  
SET @CommandTrigger = 'CREATE TRIGGER [' + @esquema + '].[upd_' + @nombreTabla + '] ON [' + @esquema + '].[' + @nombreTabla + '] FOR UPDATE ' + CHAR(13)  
     + 'NOT  FOR REPLICATION'  + CHAR(13)  
     + 'AS ' + CHAR(13)  
     +  'UPDATE ca ' + CHAR(13)  
     +  'SET ca.osLastLogin = ISNULL(suser_sname(), ''NT Trusted'')' + CHAR(13)  
     +   ', ca.osLastApp = app_name()' + CHAR(13)  
     +   ', ca.osLastDate = getdate()' + CHAR(13)  
     + CASE WHEN @Migracion = 1 THEN ', ca.EstadoMigracion = 1 ' ELSE '' END + CHAR(13)  
     +  'FROM inserted, ' + @Tabla + ' ca' + CHAR(13)  
     +  'WHERE ' + @columnaskey  
  
---------------------------------  
--> Crear Trigger.  
---------------------------------  
EXECUTE(@CommandTrigger)  
PRINT @CommandTrigger  
GOTO Exito    
  
----------------------------------------  
Exito:  
----------------------------------------  
PRINT @Tabla + ': Trigger creado con éxito.'   
GOTO FIN  
  
----------------------------------------  
NoExisteTabla:  
----------------------------------------  
PRINT @Tabla + ': No Existe Tabla.'   
GOTO FIN  
  
----------------------------------------  
NoTienePK:  
----------------------------------------  
PRINT @Tabla + ': Tabla no tiene PK.'   
GOTO FIN  
  
----------------------------------------  
FaltaNombreTabla:  
----------------------------------------  
PRINT @Tabla + ': Debe especificar nombre de Tabla válido.'   
GOTO FIN  
  
----------------------------------------  
FIN:  
----------------------------------------  
  
  
  
  

go

  
  
CREATE or alter PROCEDURE [dbo].[Seguridad_EstablecerAuditoria_pa]  
( @Tabla  VARCHAR(128) = NULL  
, @Migracion SMALLINT = 0  
)  
  
AS  
SET NOCOUNT ON  
  
-----------------------------------------------  
--> Obtener Esquema y Nombre de Tabla Solo.  
-----------------------------------------------  
  
DECLARE @esquema VARCHAR(16)  
 , @nombretabla VARCHAR(64)  
  
SELECT @esquema = CASE WHEN @Tabla IS NULL OR CHARINDEX('.',@Tabla) = 0 THEN NULL  
     ELSE SUBSTRING( @Tabla, 1, CHARINDEX( '.', @Tabla ) - 1 )  
    END  
 , @nombreTabla = CASE WHEN @Tabla IS NULL OR CHARINDEX('.',@Tabla) = 0 THEN @Tabla     
     ELSE SUBSTRING( @Tabla, CHARINDEX( '.', @Tabla ) + 1, LEN( @Tabla ) )  
    END  
  
--------------------------------------------------------------  
--> Obtener las tablas que contienen la columna XMLAUDITORIA.  
--------------------------------------------------------------  
DECLARE @nombreTablaSolo NVARCHAR(128)  
 , @nombreTablaEsquema NVARCHAR(16)  
  
 , @auditorLogin   VARCHAR(64)  
 , @auditorDate   VARCHAR(64)  
 , @auditorApp   VARCHAR(64)  
  
 , @agregaLogin   VARCHAR(512)  
 , @agregaDate   VARCHAR(512)  
 , @agregaApp   VARCHAR(512)  
  
 , @auditorLoginCreate VARCHAR(64)  
 , @auditorDateCreate VARCHAR(64)  
 , @auditorAppCreate  VARCHAR(64)  
  
 , @agregaLoginCreate VARCHAR(512)  
 , @agregaDateCreate  VARCHAR(512)  
 , @agregaAppCreate  VARCHAR(512)  
  
 , @InterfaseEstadoMigracion VARCHAR(64)  
 , @InterfaseFechaMigracion VARCHAR(64)  
 , @AgregaEstadoMigracion VARCHAR(512)  
 , @AgregaFechaMigracion  VARCHAR(512)  
  
SELECT @auditorLogin = 'osLastLogin'  
 , @auditorDate = 'osLastDate'  
 , @auditorApp = 'osLastApp'  
 , @InterfaseEstadoMigracion = 'EstadoMigracion'  
 , @InterfaseFechaMigracion = 'FechaMigracion'  
  
SELECT @auditorLoginCreate = 'osFirstLogin'  
 , @auditorDateCreate = 'osFirstDate'  
 , @auditorAppCreate = 'osFirstApp'  
  
CREATE TABLE #Tablas  
 ( table_name varchar(128)  
 , table_name_solo varchar(128)  
 , table_schema varchar(128)  
 , procesado smallint )  
  
INSERT #Tablas  
SELECT DISTINCT c.table_schema + '.' + c.table_name AS table_name  
 , c.table_name AS table_name_solo  
 , c.table_schema  
 , 0 AS procesado  
FROM INFORMATION_SCHEMA.TABLES c  
WHERE (@nombreTabla IS NULL OR c.table_Name = @nombreTabla)  
 AND (@esquema IS NULL OR c.table_schema = @esquema)  
 AND c.table_type = 'BASE TABLE'  
 AND c.table_schema NOT IN ('obsoleto','datamart')  
  
IF @@ROWCOUNT = 0  
 BEGIN  
  PRINT 'No existen tablas a afectar.'  
  GOTO FIN  
 END  
  
--------------------------------------------------------------    
--> Recorrer la tabla temporal con las tablas a modificar.    
--------------------------------------------------------------    
WHILE EXISTS(SELECT * FROM #Tablas WHERE procesado = 0)  
 BEGIN  
  --------------------------------------------------  
  --> Obtener tabla a agregar campos de AUDITORIA.  
  --------------------------------------------------  
  SELECT @nombreTabla = t.table_name  
   , @nombreTablaSolo = t.table_name_solo  
   , @nombreTablaEsquema = t.table_schema  
  FROM #Tablas t  
  WHERE t.procesado = 0  
  ORDER BY t.table_name  
    
  UPDATE #Tablas SET procesado = 1 WHERE table_name = @nombreTabla  
    
  SET @agregaLogin = ''    
  SET @agregaDate = ''    
  SET @agregaApp = ''    
  
  SET @agregaLoginCreate = ''    
  SET @agregaDateCreate = ''    
  SET @agregaAppCreate = ''    
  
  SET @AgregaEstadoMigracion = ''  
  SET @AgregaFechaMigracion = ''  
    
  --------------------------------  
  --> Agregar Columna osLastLogin  
  --------------------------------  
  IF NOT EXISTS(SELECT c.* FROM INFORMATION_SCHEMA.COLUMNS c  
     WHERE c.table_name = @nombreTablaSolo  
      AND c.table_schema = @nombreTablaEsquema  
      AND c.column_name = @auditorLogin)  
   SET @agregaLogin = 'ALTER TABLE '  
       + @nombreTabla  
       + ' ADD '  
       + @auditorLogin  
       + ' varchar(32) '  
       + ' NOT NULL CONSTRAINT DF_'  
       + @nombreTablaEsquema  
       + '_'  
       + @nombreTablaSolo  
       + '_'  
       + @auditorLogin  
       + ' DEFAULT suser_sname()'  
     
  ----------------------------------------------------------------  
  --> Agregar Columna osFirstLogin  
  ----------------------------------------------------------------  
  IF NOT EXISTS(SELECT c.* FROM INFORMATION_SCHEMA.COLUMNS c  
     WHERE c.table_name = @nombreTablaSolo  
      AND c.table_schema = @nombreTablaEsquema  
      AND c.column_name = @auditorLoginCreate)  
   SET @agregaLoginCreate = 'ALTER TABLE '  
       + @nombreTabla  
       + ' ADD '  
       + @auditorLoginCreate  
       + ' varchar(32) '  
       + ' NOT NULL CONSTRAINT DF_'  
       + @nombreTablaEsquema  
       + '_'  
       + @nombreTablaSolo  
       + '_'  
       + @auditorLoginCreate  
       + ' DEFAULT suser_sname()'  
     
  --------------------------------  
  --> Agregar Columna osLastDate  
  --------------------------------  
  IF NOT EXISTS(SELECT c.* FROM INFORMATION_SCHEMA.COLUMNS c  
     WHERE c.table_name = @nombreTablaSolo  
      AND c.table_schema = @nombreTablaEsquema  
      AND c.column_name = @auditorDate)  
   SET @agregaDate = 'ALTER TABLE '  
       + @nombreTabla  
       + ' ADD '  
       + @auditorDate  
       + ' datetime '  
       + ' NOT NULL CONSTRAINT DF_'  
       + @nombreTablaEsquema  
       + '_'  
       + @nombreTablaSolo  
       + '_'  
       + @auditorDate  
       + ' DEFAULT getdate()'  
    
  ----------------------------------------------------------------  
  --> Agregar Columna osFirstDate  
  ----------------------------------------------------------------  
  IF NOT EXISTS(SELECT c.* FROM INFORMATION_SCHEMA.COLUMNS c  
     WHERE c.table_name = @nombreTablaSolo  
      AND c.table_schema = @nombreTablaEsquema  
      AND c.column_name = @auditorDateCreate)  
   SET @agregaDateCreate = 'ALTER TABLE '  
       + @nombreTabla  
       + ' ADD '  
       + @auditorDateCreate  
       + ' datetime '  
       + ' NOT NULL CONSTRAINT DF_'  
       + @nombreTablaEsquema  
       + '_'  
       + @nombreTablaSolo  
       + '_'  
       + @auditorDateCreate  
       + ' DEFAULT getdate()'  
    
  --------------------------------  
  --> Agregar Columna osLastApp  
  --------------------------------  
  IF NOT EXISTS(SELECT c.* FROM INFORMATION_SCHEMA.COLUMNS c  
     WHERE c.table_name = @nombreTablaSolo  
      AND c.table_schema = @nombreTablaEsquema  
      AND c.column_name = @auditorApp)  
   SET @agregaApp = 'ALTER TABLE '  
       + @nombreTabla  
       + ' ADD '  
       + @auditorApp  
       + ' varchar(64) '  
       + ' NOT NULL CONSTRAINT DF_'  
       + @nombreTablaEsquema  
       + '_'  
       + @nombreTablaSolo  
       + '_'  
       + @auditorApp  
       + ' DEFAULT app_name()'  
    
  --------------------------------  
  --> Agregar Columna osFirstApp  
  --------------------------------  
  IF NOT EXISTS(SELECT c.* FROM INFORMATION_SCHEMA.COLUMNS c  
     WHERE c.table_name = @nombreTablaSolo  
      AND c.table_schema = @nombreTablaEsquema  
      AND c.column_name = @auditorAppCreate)  
   SET @agregaAppCreate = 'ALTER TABLE '  
       + @nombreTabla  
       + ' ADD '  
       + @auditorAppCreate  
       + ' varchar(64) '  
       + ' NOT NULL CONSTRAINT DF_'  
       + @nombreTablaEsquema  
       + '_'  
       + @nombreTablaSolo  
       + '_'  
       + @auditorAppCreate  
       + ' DEFAULT app_name()'  
    
  IF @Migracion = 1  
   BEGIN  
    ------------------------------------  
    --> Agregar Columna EstadoMigracion  
    ------------------------------------  
    IF NOT EXISTS(SELECT c.* FROM INFORMATION_SCHEMA.COLUMNS c  
       WHERE c.table_name = @nombreTablaSolo  
        AND c.table_schema = @nombreTablaEsquema  
        AND c.column_name = @InterfaseEstadoMigracion)  
     SET @AgregaEstadoMigracion = 'ALTER TABLE '  
           + @nombreTabla  
           + ' ADD '  
           + @InterfaseEstadoMigracion  
           + ' SMALLINT NOT NULL DEFAULT (1)' + CHAR(13)  
             
           + ' ALTER TABLE '  
           + @nombreTabla  
           + ' ALTER COLUMN '  
           + @InterfaseEstadoMigracion  
           + ' EsCeroOUno '  
      
    ------------------------------------    
    --> Agregar Columna FechaMigracion  
    ------------------------------------  
    IF NOT EXISTS(SELECT c.* FROM INFORMATION_SCHEMA.COLUMNS c    
       WHERE c.table_name = @nombreTablaSolo    
        AND c.table_schema = @nombreTablaEsquema    
        AND c.column_name = @InterfaseFechaMigracion)  
     SET @AgregaFechaMigracion = 'ALTER TABLE '     
           + @nombreTabla     
           + ' ADD '     
           + @InterfaseFechaMigracion  
           + ' DATETIME NULL '  
   END  
    
  IF LEN(@agregaLogin)   
   + LEN(@agregaDate)   
   + LEN(@agregaApp)   
   + LEN(@agregaLoginCreate)   
   + LEN(@agregaDateCreate)   
   + LEN(@agregaAppCreate)   
   + LEN(@AgregaFechaMigracion)   
   + LEN(@AgregaEstadoMigracion) > 0  
   BEGIN  
  
    BEGIN TRANSACTION  
    BEGIN TRY  
  
      PRINT 'Tabla afectada: ' + @nombreTabla    
  
      IF len(@agregaLogin)> 0  
      Begin  
       PRINT @agregaLogin    
       EXECUTE(@agregaLogin)    
      End  
  
      IF LEN(@agregaDate) > 0  
      Begin  
       PRINT @agregaDate    
       EXECUTE(@agregaDate)    
      End  
  
      IF LEN(@agregaApp)>0  
      Begin  
       PRINT @agregaApp    
       EXECUTE(@agregaApp)    
      End  
  
      IF LEN(@agregaLoginCreate) > 0  
      Begin  
       PRINT @agregaLoginCreate    
       EXECUTE(@agregaLoginCreate)    
      End  
  
      IF LEN(@agregaDateCreate) > 0  
      Begin  
       PRINT @agregaDateCreate    
       EXECUTE(@agregaDateCreate)    
      End  
  
      IF LEN(@agregaAppCreate) > 0  
      Begin  
       PRINT @agregaAppCreate    
       EXECUTE(@agregaAppCreate)    
      End  
  
      IF LEN(@AgregaestadoMigracion) > 0  
      Begin  
       PRINT @AgregaestadoMigracion    
       EXECUTE(@AgregaestadoMigracion)    
      End  
  
      IF LEN(@AgregaFechaMigracion) > 0  
      Begin  
       PRINT @AgregaFechaMigracion    
       EXECUTE(@AgregaFechaMigracion)    
      End  
  
      -------------------------------------------    
      --> Crear Trigger.    
      -------------------------------------------    
  
      EXEC DBO.Seguridad_EstablecerTrigger_pa @nombreTabla, @Migracion    
  
      COMMIT TRANSACTION    
  
    END TRY    
  
    BEGIN CATCH  
  
     ROLLBACK TRANSACTION  
  
     PRINT 'Error: ' + ERROR_MESSAGE()   
  
    END CATCH  
  
   END  
    
 END  
  
FIN:  
  
  
  
  
  
  