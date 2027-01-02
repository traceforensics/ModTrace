# ModTrace

Script de PowerShell para screenshare de Minecraft Java.

## Ejecutar

PowerShell como administrador, con Minecraft abierto:

```powershell
& ([scriptblock]::Create((irm 'https://raw.githubusercontent.com/traceforensics/ModTrace/refs/heads/main/ModTrace.ps1').TrimStart([char]0xFEFF)))
```

## Qué hace

- **Mods:** analiza los JAR, incluidos los internos, y aplica reglas de clientes.
- **javaw:** revisa argumentos JVM, módulos, DLL descargadas y memoria.
- **Java renombrado:** detecta `java`/`javaw` y sus `.pf` eliminados o renombrados.
- **Prefetch:** muestra `java`/`javaw` desde que abrió el juego.
- **DcomLaunch:** busca rutas `.jar` y cadenas de Doomsday.
- **Descargas:** marca los archivos bajados de sitios de trampas.
- **Librerías:** descarta las verificadas por hash.

## Alcance de los hallazgos

`INSTANCIA`, `DURANTE`, `HISTORICO` o `SIN_HORA`, según su relación con el javaw actual.
