# **Documentación Técnica: Analizador de Almacenamiento Pro**

## **1\. Resumen del Proyecto**

**Nombre del Script:** analizador\_disco\_v3.ps1

**Autor:** Administración de Sistemas

**Versión:** 3.0 (Optimizado con Lógica de Poda)

**Propósito:** Auditar y reportar el uso de espacio en disco en unidades locales o extraíbles, identificando elementos que superen un umbral definido por el usuario mediante un análisis recursivo de alto rendimiento.

## **2\. Requisitos Previos**

* **Sistema Operativo:** Windows 10/11 o Windows Server.  
* **Entorno:** PowerShell 5.1 o superior.  
* **Permisos:** Debe ejecutarse con privilegios de **Administrador** para acceder a rutas protegidas del sistema y calcular tamaños con precisión.  
* **Política de Ejecución:** Set-ExecutionPolicy RemoteSigned \-Scope CurrentUser.

## **3\. Lógica de Programación y Algoritmo**

El script abandona el método de escaneo lineal tradicional para implementar un algoritmo de **Poda (Pruning)**.

### **Flujo de Decisión:**

1. **Evaluación de Raíz:** El script calcula el tamaño de un elemento de nivel superior.  
2. **Comparación Lógica:** Si Tamaño\_Elemento \< Umbral\_Usuario, el script **descarta** toda la rama.  
   * *Justificación:* Matemáticamente, ninguna subcarpeta puede ser mayor que su carpeta contenedora. Esto ahorra millones de operaciones de lectura de I/O en directorios pequeños.  
3. **Profundización:** Si Tamaño\_Elemento \>= Umbral\_Usuario, el elemento se registra y se procede a inspeccionar sus hijos directos de forma recursiva.

## **4\. Análisis de Funciones Principales**

### **Get-FolderSize**

* **Entrada:** \[string\]$path  
* **Operación:** Ejecuta un Get-ChildItem \-Recurse \-File con el parámetro \-Force.  
* **Robustez:** Implementa un bloque try/catch y validaciones de Test-Path. Si una carpeta es inaccesible o está bloqueada por el sistema, devuelve 0 en lugar de detener la ejecución del hilo principal.  
* **Tipo de Datos:** Retorna valores de tipo \[double\] para prevenir errores de desbordamiento (overflow) al procesar carpetas superiores a 2.1 GB (límite del Int32).

### **Invoke-RecursiveAnalysis (Verbo Aprobado)**

* **Entrada:** \[string\]$path, \[string\]$nivelLabel  
* **Operación:** Orquestador de la lógica de poda. Decide si un objeto debe ser reportado y si la recursión debe continuar hacia niveles inferiores.  
* **Recursividad:** Se llama a sí misma para procesar subcarpetas solo si el padre cumple el criterio de tamaño.

## **5\. Gestión de Salida y Reportabilidad**

El reporte final se genera en formato .txt con las siguientes características:

* **Trazabilidad:** El nombre del archivo incluye la unidad analizada y un sello de tiempo yyyyMMdd\_HHmm (ej. Reporte\_E\_20231027\_1530.txt).  
* **Integridad de Datos:** Se utiliza Out-String \-Width 512\. Esto es crítico para evitar que PowerShell trunque las rutas de carpetas profundas con puntos suspensivos (...), asegurando que cada ruta sea legible y procesable.  
* **Categorización:** Clasifica cada entrada como CARPETA, ARCHIVO o \> Sub para facilitar la lectura jerárquica.

## **6\. Consideraciones para el Mantenimiento**

* **Optimización de I/O:** El script utiliza \-ErrorAction SilentlyContinue masivamente para evitar que las alertas de permisos denegados saturen la consola y ralenticen el proceso.  
* **Barra de Progreso:** Se implementa Write-Progress para mejorar la experiencia del usuario en unidades de gran tamaño, proporcionando feedback visual constante sobre la carpeta que se está procesando en la raíz.  
* **Ajuste de Columnas:** Si en un futuro se requieren rutas más largas de 512 caracteres, se debe modificar el parámetro \-Width en la sección 6 del script.

## **7\. Diagrama de Flujo Lógico**

1. **Input:** Letra unidad, Unidad medida (M/G), Tamaño mínimo.  
2. **Cálculo de Factor:** Conversión a Bytes.  
3. **Loop Raíz:** Para cada elemento en X:\\ \-\> Invoke-RecursiveAnalysis.  
4. **Condición de Tamaño:** Tamaño \>= Límite?  
   * **No:** Siguiente elemento.  
   * **Sí:** Registrar en $global:reporteCompleto \-\> Buscar hijos \-\> Repetir.  
5. **Output:** Formatear tabla \-\> Exportar a TXT.
