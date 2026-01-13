# --- ANALIZADOR DE DISCO PROFESIONAL OPTIMIZADO (LÓGICA DE PODA) ---
Write-Host "Iniciando Herramienta de Auditoría de Almacenamiento (Modo Optimizado)..." -ForegroundColor Cyan

# 1. Parámetros de Unidad e Interfaz
$letra = Read-Host "Introduce la letra de la unidad a analizar (ej. C, D, E)"
$rutaRaiz = "$($letra):\"

if (!(Test-Path $rutaRaiz)) {
    Write-Host "Error: La unidad $($rutaRaiz) no está disponible o no existe." -ForegroundColor Red
    return
}

$unidadMedida = Read-Host "Escoger unidad de filtro: (M) para MB o (G) para GB"
$tamanoMinimoInput = Read-Host "Indica el tamaño mínimo para mostrar en el reporte"

# 2. Configuración de Filtros y Nombre de Archivo
$factor = if ($unidadMedida -eq "G") { [double]1GB } else { [double]1MB }
$umLabel = if ($unidadMedida -eq "G") { "GB" } else { "MB" }
$limiteBytes = [double]$tamanoMinimoInput * $factor

$fechaHora = Get-Date -Format "yyyyMMdd_HHmm"
$archivoSalida = "Reporte_$($letra)_$($fechaHora).txt"

# Variable global para almacenar el reporte
$global:reporteCompleto = @()

# 3. Función de Cálculo de Tamaño (Eficiente)
function Get-FolderSize {
    param($path)
    
    if ($path -like "*Comercial*") {
        Write-Host ">>> Analizando tamaño de carpeta crítica: ($path)" -ForegroundColor Blue
    }

    if (!(Test-Path $path)) { return [double]0 }
    
    try {
        # Obtenemos solo los archivos para sumar su tamaño
        $files = Get-ChildItem $path -Recurse -File -ErrorAction SilentlyContinue -Force
        if ($null -eq $files) { return [double]0 }

        $size = ($files | Measure-Object -Property Length -Sum).Sum
        
        if ($size) {
            return [double]$size
        } else {
            return [double]0
        }
    }
    catch {
        return [double]0
    }
}

# 4. Función de Análisis Recurrente con PODA (Nombre corregido a Verbo Aprobado)
# Esta función es la que optimiza el tiempo: si el padre es pequeño, no mira a los hijos.
function Invoke-RecursiveAnalysis {
    param(
        [string]$path,
        [string]$nivelLabel
    )

    # Obtenemos el tamaño del elemento actual
    $tamanioActual = [double]0
    $item = Get-Item $path -ErrorAction SilentlyContinue
    if ($null -eq $item) { return }

    $esCarpeta = $item.PSIsContainer

    if ($esCarpeta) {
        $tamanioActual = Get-FolderSize $path
    } else {
        $tamanioActual = [double]$item.Length
    }

    # Lógica de PODA: Solo si el tamaño es >= al límite, procesamos y profundizamos
    if ($tamanioActual -ge $limiteBytes) {
        
        # Muestra el hallazgo en consola
        Write-Host ("[!] ENCONTRADO: {0:N2} $umLabel -> $path" -f ($tamanioActual / $factor)) -ForegroundColor Green
        
        $global:reporteCompleto += [PSCustomObject]@{
            Nivel  = $nivelLabel
            Nombre = $item.Name.ToUpper()
            Tamaño = "{0:N2} $umLabel" -f ($tamanioActual / $factor)
            Ruta   = $path
        }

        # Si es carpeta, exploramos sus hijos directos (Recursión controlada)
        if ($esCarpeta) {
            $hijos = Get-ChildItem -Path $path -Directory -ErrorAction SilentlyContinue
            foreach ($hijo in $hijos) {
                # Llamada recursiva usando el nuevo nombre aprobado
                Invoke-RecursiveAnalysis -path $hijo.FullName -nivelLabel "  > Sub"
            }
        }
    }
}

# 5. Ejecución Principal
$elementosRaiz = Get-ChildItem -Path $rutaRaiz -ErrorAction SilentlyContinue
$totalElementos = $elementosRaiz.Count
$contador = 0

Write-Host "`nEscaneando $($rutaRaiz) con filtro de $($tamanoMinimoInput) $($umLabel)...`n" -ForegroundColor Yellow

foreach ($item in $elementosRaiz) {
    $contador++
    $porcentaje = ($contador / $totalElementos) * 100
    
    Write-Progress -Activity "Auditoría de Disco $($letra):" `
        -Status "Analizando raíz: $($item.Name)" `
        -PercentComplete $porcentaje `
        -CurrentOperation "$contador de $totalElementos elementos base"

    # Calculamos la etiqueta de nivel antes de pasarla
    $label = "ARCHIVO"
    if ($item.PSIsContainer) { $label = "CARPETA" }

    # Iniciamos la cadena de análisis desde la raíz usando el nuevo nombre
    Invoke-RecursiveAnalysis -path $item.FullName -nivelLabel $label
}

# 6. Generación de Reporte y Cierre
if ($global:reporteCompleto.Count -gt 0) {
    # FIX: Se añade Out-String con un ancho de 512 para evitar el truncamiento de rutas largas en el archivo de texto
    $global:reporteCompleto | Format-Table -AutoSize | Out-String -Width 512 | Out-File -FilePath $archivoSalida
    
    # Muestra un resumen rápido en pantalla
    $global:reporteCompleto | Format-Table -AutoSize
    
    Write-Host "`nAnálisis completado satisfactoriamente." -ForegroundColor Green
    Write-Host "Resultados guardados en: $archivoSalida" -ForegroundColor Cyan
}
else {
    Write-Host "`nNo se encontraron elementos que superen el límite de $tamanoMinimoInput $umLabel." -ForegroundColor White
}