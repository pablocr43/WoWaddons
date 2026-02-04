# OneBag - Addon para WoW TBC Classic

## Descripción
OneBag es un addon para World of Warcraft: The Burning Crusade Classic que unifica todas tus bolsas en una sola ventana grande, mostrando todos los objetos juntos en lugar de tener que abrir cada bolsa individualmente.

## Características

- ✅ Muestra todas las bolsas (mochila + 4 bolsas adicionales) en una única ventana
- ✅ Cuadrícula organizada de 8 columnas x 10 filas
- ✅ Muestra la cantidad de oro actual
- ✅ Contador de espacios usados/totales
- ✅ Tooltips completos al pasar el ratón
- ✅ Arrastra y suelta objetos
- ✅ Ventana movible (arrastra desde cualquier parte)
- ✅ Guarda la posición de la ventana
- ✅ Borde de calidad de objetos (épico, raro, etc.)
- ✅ Cooldowns visibles en los objetos
- ✅ Reemplaza completamente las bolsas originales del juego

## Instalación

1. Descarga los archivos del addon
2. Crea una carpeta llamada `OneBag` en tu directorio de addons:
   - Windows: `C:\Program Files (x86)\World of Warcraft\_classic_\Interface\AddOns\OneBag\`
   - Mac: `Applications/World of Warcraft/_classic_/Interface/AddOns/OneBag/`

3. Coloca los archivos dentro de la carpeta:
   ```
   OneBag/
   ├── OneBag.toc
   └── OneBag.lua
   ```

4. Reinicia el juego o recarga la interfaz con `/reload`

5. En la pantalla de selección de personaje, asegúrate de que el addon esté activado

## Uso

### Abrir las bolsas
El addon reemplaza automáticamente las bolsas originales. Puedes abrir la ventana unificada de varias formas:

- Presiona `B` (tecla por defecto de la mochila)
- Haz clic en el icono de la mochila en la interfaz
- Usa el comando `/onebag` o `/ob`

### Cerrar las bolsas
- Haz clic en el botón X de la ventana
- Presiona `Escape`
- Presiona `B` de nuevo

### Mover la ventana
- Haz clic izquierdo y arrastra desde cualquier parte de la ventana
- La posición se guarda automáticamente

### Usar objetos
- **Clic izquierdo**: Usar el objeto
- **Clic derecho**: Acciones secundarias (equipar, comer, etc.)
- **Arrastrar**: Mover objetos entre slots o venderlos

## Comandos

- `/onebag` - Abre/cierra la ventana de bolsas
- `/ob` - Atajo del comando anterior
- `/reload` - Recarga la interfaz (útil tras cambios)

## Configuración

El addon guarda automáticamente:
- La posición de la ventana en tu pantalla

## Compatibilidad

- ✅ World of Warcraft Classic (Vanilla)
- ✅ The Burning Crusade Classic
- ✅ WoW Anniversary (TBC)

**Versión de interfaz**: 20504 (TBC Classic)

## Problemas conocidos

Si las bolsas originales siguen apareciendo:
1. Usa `/reload` para recargar la interfaz
2. Asegúrate de que no tienes otros addons de bolsas instalados que puedan causar conflictos
3. Desactiva otros addons de bolsas en el menú de addons

## Personalización

Puedes modificar el tamaño de la cuadrícula editando estas variables en `OneBag.lua`:

```lua
local ROWS = 10          -- Número de filas
local COLS = 8           -- Número de columnas
local BUTTON_SIZE = 37   -- Tamaño de cada slot
local BUTTON_SPACING = 5 -- Espaciado entre slots
```

Después de modificar, guarda el archivo y usa `/reload` en el juego.

## Créditos

Desarrollado para la comunidad de WoW Classic/TBC Classic.

## Soporte

Si encuentras algún problema o tienes sugerencias, puedes:
- Reportar bugs
- Sugerir mejoras
- Compartir el addon con tus compañeros de hermandad

¡Disfruta de una experiencia de bolsas más limpia y organizada!
