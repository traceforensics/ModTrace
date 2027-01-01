# ModTrace

ModTrace es una herramienta local de apoyo para revisar instalaciones de
Minecraft Java durante un screenshare autorizado. Busca indicadores en mods,
archivos relacionados con la JVM, el proceso del juego y algunas fuentes de
historial de Windows. Sus resultados sirven para orientar una revisión manual;
no certifican que un equipo esté limpio ni prueban por sí solos que un
indicador sea un cheat.

## Requisitos

- Windows 10 u 11.
- Windows PowerShell 5.1.
- No requiere módulos ni paquetes externos.
- Se recomienda PowerShell de 64 bits. Sin privilegios de administrador,
  algunas comprobaciones del proceso, sus módulos y su memoria pueden quedar
  sin revisar. El programa informa estas limitaciones.

El motor auxiliar está escrito en C# y se compila en el proceso de PowerShell
con `Add-Type`. ModTrace inspecciona archivos como datos: no ejecuta ni carga
JARs, clases Java o DLL analizadas, y no escribe en la memoria del juego.

## Uso

Abre PowerShell en la carpeta del script y ejecuta:

```powershell
.\ModTrace.ps1
```

Sin `-Carpeta`, ModTrace intenta identificar Minecraft entre los procesos Java
abiertos. En una consola interactiva permite elegir la detección automática o
indicar una carpeta manualmente. Si no encuentra una instancia, puede pedir
una ruta o buscar perfiles conocidos.

Para analizar una carpeta `mods` concreta y exportar el informe:

```powershell
.\ModTrace.ps1 -Carpeta "C:\Users\Jugador\AppData\Roaming\.minecraft\mods" -Exportar ".\Reportes"
```

Para no consultar servicios externos:

```powershell
.\ModTrace.ps1 -SinInternet -Exportar ".\Reportes" -NoPause
```

`-NoPause` evita la pausa final; resulta útil para automatizar una ejecución
local o iniciarla desde otra consola. No cambia el alcance del análisis.

## Parámetros

| Parámetro | Función |
| --- | --- |
| `-Carpeta <ruta>` | Usa una carpeta indicada como ubicación inicial para buscar archivos. Para una revisión de mods, indica la carpeta `mods`. |
| `-Profundo` | Amplía la búsqueda de archivos ZIP/JAR al perfil del usuario, la Papelera y unidades extraíbles detectables. Puede tardar y recorrer muchos archivos. |
| `-SinInternet` | Desactiva las consultas de hashes a Modrinth y Megabase. |
| `-Megabase` | Habilita una consulta opcional a Megabase para hashes que no coincidan en Modrinth. Los hashes se envían a ese servicio externo. |
| `-Exportar <carpeta>` | Escribe los informes HTML y JSON en la carpeta indicada. El valor es una ruta, no un switch; por eso `-Exportar` solo no es válido. |
| `-Firmas <archivo>` | Carga reglas personalizadas JSON o el formato de texto heredado. Si se omite, busca `ModTrace.signatures.json` junto al script. |
| `-NoPause` | No espera que se presione Enter al finalizar. |

Las consultas de Modrinth envían hashes SHA-1 por lotes, no archivos. No se
suben JARs, reportes ni contenidos analizados. `-SinInternet` desactiva también
Megabase aunque se haya indicado `-Megabase`.

## Qué analiza

### Descubrimiento y archivos

- Busca procesos `java.exe` y `javaw.exe` e intenta reconocer la instancia de
  Minecraft, su carpeta de juego, el proceso padre y la hora de inicio.
- Usa argumentos y referencias de la JVM, classpath, carpetas de mods
  detectadas y algunas ubicaciones conocidas de perfiles y launchers para
  reunir archivos relacionados.
- Examina archivos JAR/ZIP y archivos con extensiones como `.disabled`.
  Durante `-Profundo`, también identifica archivos con cabecera ZIP `PK`
  aunque tengan otra extensión.
- Calcula SHA-1 y SHA-256, consulta el flujo `Zone.Identifier` y revisa flujos
  alternativos de datos.
- Inspecciona metadatos de Fabric, Quilt, Forge y NeoForge, manifiestos Java,
  entrypoints, referencias de mixins/refmaps y clases de dependencias
  incrustadas. El análisis de dependencias anidadas tiene límites de
  profundidad y tamaño.

### Análisis de código

El motor C# analiza los nombres de las entradas ZIP y datos de archivos
`.class`, incluidos nombres de clases, métodos y cadenas del constant pool.
También busca los indicadores definidos en el script y en el archivo de
firmas. No descompila clases ni interpreta su comportamiento.

Los nombres ofuscados, caracteres inusuales, cifrado, entropía alta,
marcadores de herramientas de ofuscación, módulos con nombres conocidos,
webhooks, APIs de carga dinámica o `ProcessBuilder` son señales para
contextualizar. La ofuscación o una palabra aislada no demuestra actividad
maliciosa.

### Proceso y memoria

Si identifica Minecraft abierto, puede revisar argumentos JVM, módulos
cargados en `javaw.exe`, estado de firma de algunas DLL, regiones de memoria
legibles, cadenas configuradas en UTF-8/UTF-16LE, cabeceras PE en memoria
privada ejecutable, hilos fuera de módulos y procesos con acceso al proceso
del juego. Estos datos pueden producir indicadores que necesitan corroboración;
por ejemplo, una cadena encontrada en memoria no demuestra que un cliente esté
activo.

También intenta asociar referencias de Java Prefetch con JARs y consulta
`latest.log` para comparar Mod IDs. Una referencia de classpath, Prefetch o
log no demuestra que se haya cargado cada clase ni que ese archivo exacto se
haya ejecutado.

### Historial de Windows disponible

Cuando existen reglas de dominio configuradas, busca coincidencias en el
archivo `hosts` y la caché DNS. También consulta eventos Sysmon 7, 8 y 10
relacionados con el PID y periodo del proceso Minecraft, si el registro está
disponible.

Las demás fuentes no implementadas se listan explícitamente en
**Scan Limitations**; no deben interpretarse como comprobaciones limpias.

## Reglas personalizadas

El archivo `ModTrace.signatures.json` que acompaña al script contiene
actualmente una lista vacía. No incluye firmas externas de clientes sin fuente
trazable y validación con muestras. No agregues reglas como si estuvieran
probadas cuando no lo están.

El formato JSON requiere versión 1 y, por cada regla, los campos `client`,
`type`, `value`, `source`, `tested` y `weight`:

```json
{
  "version": 1,
  "signatures": [
    {
      "client": "Nombre documentado",
      "type": "text",
      "value": "indicador documentado",
      "source": "URL o referencia verificable",
      "tested": false,
      "weight": 10
    }
  ]
}
```

El ejemplo es solo la estructura del formato, no una firma real ni una
recomendación para detectar un cliente concreto. Los tipos aceptados son
`class`, `text`, `hex`, `file`, `folder`, `domain` y `hash`. Los valores `hex`
deben ser pares de dígitos hexadecimales; `hash` acepta SHA-1 o SHA-256. El
peso va de 0 a 100 y se registra con la evidencia; no convierte por sí solo
una coincidencia en prueba. Las reglas `hex` se comparan con bytes crudos de
archivos `.class`.

El formato heredado de texto acepta una regla por línea; `hex:` al inicio
indica una regla hexadecimal. Para reglas nuevas, se recomienda JSON porque
permite conservar fuente, estado de prueba y peso.

## Cómo interpretar el resultado

- **RED / ROJO:** una regla de corroboración del programa consideró que hay
  evidencia suficiente para priorizar la revisión. Revisa las evidencias
  exactas y sus fuentes.
- **YELLOW / AMARILLO:** hay un indicador que necesita contexto. No equivale a
  una detección confirmada.
- **INFO:** información contextual, como una referencia o un hash sin
  coincidencia en un catálogo.
- **GREEN:** el SHA-1 coincide exactamente con un archivo registrado en
  Modrinth. Esto verifica una coincidencia de registro, no una firma digital
  ni la seguridad del archivo.
- **UNCHECKED:** una fuente o archivo no pudo revisarse o el análisis quedó
  incompleto. No significa que el elemento esté limpio.

La ausencia de hallazgos no garantiza que el sistema esté limpio. Contrasta
cada indicador con el launcher, los mods esperados, el momento del análisis y
las limitaciones mostradas.

## Informes

Con `-Exportar`, el script crea un archivo HTML para lectura y un JSON con los
datos estructurados. El HTML agrupa el resumen, hallazgos prioritarios,
evidencia de clientes, mods, archivos, análisis de código, limitaciones,
información del sistema y línea de tiempo. Los detalles técnicos se pueden
expandir en el reporte.

Los informes pueden contener nombres de equipo, rutas locales, nombres de
procesos, PID, hashes y evidencias. Guárdalos y compártelos con cuidado. El
programa no los envía a ningún servidor.

## Límites conocidos

En esta versión no se revisan el USN Journal, BAM, UserAssist, Amcache,
metadatos `$I` de la Papelera, registros de Defender, manipulación de servicios
forenses o cambios de hora, rastros de DcomLaunch ni perfiles de autoclickers.
Tampoco se recorren de forma completa todas las carpetas `versions`,
`libraries` y `config` de cada launcher; se consideran archivos relacionados
que el proceso, Prefetch u otras fuentes visibles referencien.

El análisis no garantiza detectar manual mapping, cheats externos o de kernel,
rastros borrados ni clases que ya no estén presentes en la memoria legible.
La visibilidad de procesos, módulos, eventos y memoria depende de permisos,
arquitectura de PowerShell, configuración de Windows y disponibilidad de los
registros.
