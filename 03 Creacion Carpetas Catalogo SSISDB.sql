USE SSISDB;
GO


DECLARE 
    @Orquestador NVARCHAR(50) = N'Procesos',  -- Nombre del orquestador
    @Origen NVARCHAR(50)      = N'SatelliteCore',        -- Sistema origen
    @Destino NVARCHAR(50)     = N'Stagin',        -- Sistema destino
    @FolderName NVARCHAR(200),
    @FolderId BIGINT;

/* Formato del nombre de la carpeta */
SET @FolderName = CONCAT(@Orquestador, '_',@Origen, '_', @Destino);

/* Verificar si la carpeta ya existe */
IF NOT EXISTS (SELECT 1 FROM SSISDB.catalog.folders WHERE name = @FolderName)
BEGIN
    EXEC SSISDB.catalog.create_folder 
         @folder_name = @FolderName,
         @folder_id   = @FolderId OUTPUT;

    PRINT CONCAT('Carpeta creada correctamente: ', @FolderName, ' | folder_id = ', @FolderId);
END
ELSE
BEGIN
    SELECT @FolderId = folder_id 
    FROM SSISDB.catalog.folders 
    WHERE name = @FolderName;

    PRINT CONCAT('La carpeta ya existe: ', @FolderName, ' | folder_id = ', @FolderId);
END
GO
