# Fork de Moonlight iOS con botones táctiles

Fork de [moonlight-ios](https://github.com/moonlight-stream/moonlight-ios) para iPad. Meta final: una capa de botones táctiles sobre el stream que envía teclas al PC, para jugar novelas visuales y juegos por turnos en casa, por red local.

El plan completo, con etapas y criterios de aceptación, está en [docs/design-document.md](docs/design-document.md). Léelo antes de proponer trabajo y mantenlo al día cuando cambie una decisión.

## Etapa actual

**Etapa 2: botones táctiles fijos.** Una capa de botones sobre el stream envía teclas al PC: flechas, Enter, Espacio, Escape y Ctrl. El layout está fijo en el código, sin perfiles ni editor. Va en [KeyButtonOverlay.m](Limelight/Input/KeyButtonOverlay.m); el diseño y los criterios están en la sección "Etapa 2" del documento de diseño.

La etapa 1 (toque = clic izquierdo) cumplió sus criterios el 9 de diciembre de 2026.

Cada etapa arranca solo cuando la anterior cumple sus criterios. No adelantes trabajo de la etapa 3 (perfiles) ni de las siguientes sin que te lo pidan.

## Cómo se trabaja aquí

- **No hay Mac.** El desarrollo es en Windows. Aquí no se puede compilar, ejecutar ni probar la app.
- **Compilar = GitHub Actions.** [.github/workflows/build-ipa.yml](.github/workflows/build-ipa.yml) genera un `.ipa` sin firmar como artifact en cada push a `master`, tag `v*` o pull request. Revisa el resultado con `gh run list` y `gh run view --log-failed`.
- **El `.ipa` se baja a `builds/`.** Cuando `build-ipa` pase, descárgalo sin que te lo pidan: `gh run download <run-id> -R CamiloRC07/moonlight-ios -D builds`. La carpeta está excluida de git en `.git/info/exclude`.
- **Probar = el usuario, en su iPad.** Instala el `.ipa` con Sideloadly y prueba contra Apollo. Con Apple ID gratuito la app caduca a los 7 días.
- Un cambio de código no está verificado hasta que el workflow pasa. Que funcione en el iPad solo lo puede confirmar el usuario: dile qué probar y no lo des por hecho.
- El `ci.yml` de upstream (simulador iOS y tvOS) también corre en cada push. No lo modifiques.

## Repositorio

- `origin`: [CamiloRC07/moonlight-ios](https://github.com/CamiloRC07/moonlight-ios), fork público (GPLv3). `upstream`: `moonlight-stream/moonlight-ios`. Rama principal: `master`.
- Submódulos: `moonlight-common/moonlight-common-c` (protocolo; trae `enet` y `nanors`) y `X1Kit`. Tras clonar: `git submodule update --init --recursive`. No se editan.
- Traer cambios de Moonlight: `git fetch upstream` y `git merge upstream/master`.
- Código en Objective-C, sin Swift. Una sola dependencia de Swift Package Manager (OpenSSL).

| Ruta | Qué es |
| --- | --- |
| `Limelight/` | La app iOS/iPadOS (target `Moonlight`) |
| `Limelight/Input/` | Entrada: toques, teclado, mouse, mandos |
| `Limelight/Stream/` | Conexión y decodificación de video |
| `Limelight/ViewControllers/` | Pantallas: lista de PCs, ajustes, stream |
| `Moonlight TV/` | Target tvOS. No se usa ni se toca |
| `libs/` | FFmpeg, SDL2 y opus precompilados |
| `docs/` | Documentación propia del fork |

## Reglas del fork

- **Código nuevo en archivos nuevos.** Toca lo mínimo de los archivos de Moonlight, para que `git merge upstream/master` no dé conflictos. Cuando haya que engancharse al código original, que sea una llamada corta hacia el archivo nuevo.
- **Archivos nuevos se registran a mano en `Moonlight.xcodeproj/project.pbxproj`.** No hay Xcode para hacerlo. Cada `.m` necesita cuatro entradas (`PBXBuildFile`, `PBXFileReference`, su grupo y la fase `Sources` del target `Moonlight`). Copia el patrón de `AbsoluteTouchHandler.m`. Si falta una, el archivo no compila o no enlaza, y eso solo se ve en CI.
- **Nada para el PC.** Apollo se usa sin modificar. Ninguna etapa agrega una app o un script en el PC.
- **Fuera de alcance:** audio, juegos de latencia mínima (FPS), App Store, Android, tvOS.
- No cambies el modelo de Core Data (`Limelight.xcdatamodeld`) sin necesidad: cada cambio exige una versión nueva del modelo.
- Documentación y mensajes al usuario en español. Código, identificadores y comentarios de código en inglés, como el resto de Moonlight.

## Entrada: lo que ya existe en Moonlight

- [StreamView.m](Limelight/Input/StreamView.m) recibe todos los toques. Los ofrece primero a `OnScreenControls` y, si no los consume, al `touchHandler`.
- `touchHandler` depende del ajuste `absoluteTouchMode` (`Touch Mode` en la pantalla de ajustes):
  - `Touchpad` (por defecto): [RelativeTouchHandler.m](Limelight/Input/RelativeTouchHandler.m). El dedo mueve el cursor como en un trackpad.
  - `Touchscreen`: [AbsoluteTouchHandler.m](Limelight/Input/AbsoluteTouchHandler.m). El cursor salta al punto tocado y se presiona el botón izquierdo; se suelta al levantar el dedo. Dedo quieto 0,65 s = clic derecho. Ignora toques con más de un dedo. **Este es el modo del proyecto.**
- `OnScreenControls` es el mando virtual de Moonlight (botones de gamepad). Se desactiva en modo `Touchscreen`. No es la capa de botones de este proyecto.
- `KeyButtonOverlay` (propio del fork) es la capa de botones que envía teclas. Es una vista hermana encima del `UIScrollView` que contiene a `StreamView`, y solo se crea en modo `Touchscreen`. [StreamFrameViewController.m](Limelight/ViewControllers/StreamFrameViewController.m) la crea y le pide soltar las teclas antes de cortar el stream. Los toques que no caen en un botón pasan al video. `AbsoluteTouchHandler` cuenta solo los dedos sobre el video (`touchesForView:`), para que un dedo sobre un botón no deje un clic pegado.
- El target tvOS también compila `StreamFrameViewController.m`, pero no `KeyButtonOverlay.m`. Una referencia nueva a la clase en ese archivo va dentro de `#if !TARGET_OS_TV`, o el `CI` de tvOS falla al enlazar.
- Mouse: `LiSendMousePositionEvent` y `LiSendMouseButtonEvent`. Teclado: `LiSendKeyboardEvent(keyCode, KEY_ACTION_DOWN | KEY_ACTION_UP, modifiers)` con códigos de tecla virtual de Windows (`0x0d` = Enter). Todas vienen de `moonlight-common-c`.
- `StreamView` lleva en `keysDown` las teclas presionadas. [StreamFrameViewController.m](Limelight/ViewControllers/StreamFrameViewController.m) corta el stream al pasar la app a segundo plano.

## Qué se transmite

Apollo captura una pantalla completa de Windows, nunca una ventana. Decisión del proyecto: Apollo crea una pantalla virtual con la resolución del iPad y el juego corre a pantalla completa en ella.

- Moonlight: resolución `Full` (nativa) y `Touch Mode` en `Touchscreen`.
- Apollo: entrada del juego con `Always use Virtual Display`. El iPad necesita el permiso `Mouse Input` (y `Keyboard Input` desde la etapa 2).
- Un juego 16:9 en el iPad deja franjas negras arriba y abajo. Son el lugar natural para los botones de la etapa 2.

El detalle y lo que falta comprobar en el PC real están en la sección "Qué se transmite" del documento de diseño.
