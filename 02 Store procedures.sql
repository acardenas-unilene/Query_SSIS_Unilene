use LHWNTCSECS
go

CREATE PROCEDURE [LHWNT].Procesamiento_validarEjecucion_pa
    @idproceso int,
    @pasa int OUTPUT
AS
BEGIN
/*
DECLARE @pasaPRoceso INT;
EXEC LHWNT.Procesamiento_validarEjecucion_pa   @idproceso = 2,  @pasa = @pasaPRoceso OUTPUT;
select @pasaPRoceso
*/

declare @aplicaRangoDias smallint, @diainicio int, @diafin int, @frecuencia varchar(20)
declare @pasaProceso int=0

select 
@aplicaRangoDias=aplicarangodias, 
@diainicio = diainicio,
@diafin = diafin,
@frecuencia=frecuencia
from  [LHWNT].[ProcesoNTCSE] with (nolock)
where idproceso=@idproceso

declare @diaActual int = day(getdate())
declare @mesActual int = month(getdate())
if ltrim(rtrim(upper(@frecuencia)))='DIARIO' OR ltrim(rtrim(upper(@frecuencia)))='MENSUAL'

BEGIN
	if @aplicaRangoDias=0
		set @pasaProceso=1	
	
	if @aplicaRangoDias=1 and @diaActual between @diainicio and @diafin
		set @pasaProceso=1		
END
else
if ltrim(rtrim(upper(@frecuencia)))='SEMESTRAL'
BEGIN
	if @aplicaRangoDias=0
		set @pasaProceso=1	
	
	if @aplicaRangoDias=1 and @diaActual between @diainicio and @diafin and (@mesActual=1 or @mesActual=7)
		set @pasaProceso=1		
END



select @pasa=@pasaProceso 

END

go

