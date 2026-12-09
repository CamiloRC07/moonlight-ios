# Handoff: fork de Moonlight iOS con botones táctiles

Dec 6, 2026 · @Camilo

## Objetivo y alcance

El proyecto es un fork de Moonlight para iPad que agrega una capa de botones táctiles sobre el stream y los traduce a teclas del PC. La primera meta es más chica: comprobar que tocar la pantalla del iPad produce un clic izquierdo dentro de un juego real. Los botones vienen después.

- **Uso:** novelas visuales y juegos por turnos, dentro de la casa, por red local.
- **Se hereda de Moonlight:** video PC → iPad y toque como mouse.
- **Se agrega:** botones en pantalla que envían teclas, luego perfiles por juego y un editor.
- **Fuera de alcance:** audio (se usan audífonos Bluetooth en el PC), juegos que exigen latencia mínima (FPS), App Store y Android.

## Arquitectura

Solo cambia el iPad: el PC usa Apollo tal cual.

```text
PC (sin cambios)                                         iPad (fork de Moonlight)
┌────────────────────────────────────┐                  ┌────────────────────────────────────┐
│ Juego (Windows)                    │                  │ Stream de Moonlight                │
│ Recibe clics y teclas como de un   │                  │ Decodifica y muestra el video      │
│ mouse y un teclado reales          │                  │ Toque = clic izquierdo (etapa 1)   │
├────────────────────────────────────┤      video       ├────────────────────────────────────┤
│ Apollo                             │ ───────────────▶ │ Capa de botones (nuevo, etapa 2)   │
│ Pantalla virtual del tamaño del    │                  │ Tocar: tecla presionada            │
│ iPad                               │  clics y teclas  │ Soltar: tecla soltada              │
│ Captura y codifica el video        │ ◀─────────────── │                                    │
│ Inyecta teclas y mouse en Windows  │                  │                                    │
└────────────────────────────────────┘                  └────────────────────────────────────┘
```

El PC corre [Apollo](https://github.com/ClassicOldSong/Apollo) sin modificar: transmite el video y aplica en Windows los clics y las teclas que recibe. Todo el desarrollo ocurre en el fork de Moonlight del iPad, y ninguna etapa planificada necesita una app propia en el PC.

## Qué se transmite: una pantalla completa, no la ventana del juego

Apollo captura una pantalla entera de Windows. No sabe capturar una sola ventana. Lo que Apollo llama "app" es solo un comando que se ejecuta al empezar el stream; el video sigue siendo la pantalla completa.

**Decisión:** se transmite una pantalla virtual que Apollo crea con la resolución del iPad, y el juego corre a pantalla completa en ella. El stream es la pantalla entera, pero en el iPad se ve solo el juego.

La pantalla virtual es una función de Apollo (driver SudoVDA): aparece como un monitor más al empezar el stream, con la resolución y los fps que pide el cliente, y se quita al cerrar la app. Apollo le da una identidad fija por cliente, así que Windows recuerda su configuración entre sesiones.

**Configuración**

| Dónde | Ajuste | Para qué |
| --- | --- | --- |
| Apollo | Driver SudoVDA instalado | Sin él no se crea la pantalla virtual |
| Apollo | Una entrada por juego con `Always use Virtual Display` | El stream usa la pantalla virtual y no el monitor |
| Windows | La primera vez, con el stream abierto: `Win + P` → `Extender`, cerrar la app en Moonlight (Quit) y abrirla de nuevo | Windows parte duplicando la pantalla del notebook y Apollo cae a transmitir esa pantalla a 1920x1080. Se hace una sola vez; Windows lo recuerda |
| Windows | Escala de la pantalla virtual entre 150 % y 200 %, en Configuración → Pantalla | A 100 % todo se ve diminuto en el iPad. La escala es por pantalla y no cambia la del notebook |
| Moonlight | Resolución `Full` (nativa del iPad) | La pantalla virtual tiene los mismos píxeles que el iPad |
| Moonlight | `Touch Mode`: `Touchscreen` | El toque hace clic en el punto tocado |
| Juego | Pantalla completa o ventana sin bordes | No se ven escritorio ni barra de tareas |

**Proporción de pantalla.** El iPad es más cuadrado (entre 4:3 y 3:2) que la mayoría de los juegos (16:9). Un juego 16:9 a pantalla completa deja franjas negras arriba y abajo, y esas franjas son espacio libre para los botones de la etapa 2. Si un juego se estira en vez de dejar franjas, se elige en Moonlight una resolución personalizada 16:9 y las franjas las pone Moonlight. En los dos casos el toque cae en el punto correcto, porque Moonlight convierte el toque a coordenadas del área de video.

**Por qué no solo la ventana:** exigiría una app propia en el PC que capture la ventana, y eso está fuera de alcance.

**Comprobado en la etapa 1** (9 de diciembre de 2026, en este PC):

- El juego abre en la pantalla virtual, no en el monitor.
- El monitor físico vuelve solo al cerrar el stream.
- Un juego 16:9 se ve con franjas negras arriba y abajo, no estirado.

**Idea si faltara espacio para los botones:** achicar la imagen del juego conservando su proporción, para agrandar las franjas. No se hace mientras los botones quepan en las franjas que ya existen.

## Etapa 1: toque = clic izquierdo (línea base)

La etapa 1 termina cuando tocar la pantalla del iPad hace clic izquierdo en ese mismo punto de un juego real del PC. Nada más: sin botones, sin teclas, sin perfiles.

Moonlight ya hace esto con `Touch Mode` en `Touchscreen`, así que la etapa 1 no agrega código. El trabajo es dejar funcionando la cadena completa: compilar, instalar, conectar y transmitir.

**Requisitos**

1. El fork compila en CI sin cambios al código de Moonlight y publica un .ipa sin firmar.
2. El .ipa se instala en el iPad con Sideloadly.
3. La app empareja con Apollo y transmite de forma estable por red local, con la configuración de la sección anterior.
4. Tocar la pantalla mueve el cursor al punto tocado y hace clic izquierdo.

Comportamiento que viene de Moonlight y no se cambia en esta etapa: arrastrar el dedo arrastra con el botón izquierdo, y mantener el dedo quieto 0,65 s hace clic derecho.

**Criterios de aceptación**

- [x] El workflow `build-ipa` termina en verde y publica el .ipa
- [x] La app abre en el iPad y empareja con Apollo
- [x] El iPad muestra el juego a pantalla completa, sin escritorio ni barra de tareas
- [x] Un toque hace clic izquierdo en el mismo punto del juego, en el centro y en las esquinas
- [x] Avanzar el texto de una novela visual tocando la pantalla
- [x] Ningún clic queda pegado al desconectar o al mandar la app a segundo plano

Cumplidos todos el 9 de diciembre de 2026, probado en el iPad contra Apollo v0.4.6.

## Etapa 2: botones táctiles fijos

La etapa 2 termina cuando un botón fijo en pantalla avanza un diálogo o navega un menú en un juego real del PC. Sin perfiles ni editor: el layout vive en el código.

**Requisitos**

1. Capa de botones encima del video, con layout fijo: flechas (↑ ↓ ← →), Enter, Espacio, Escape y Ctrl.
2. Cada botón envía tecla presionada al tocar y tecla soltada al levantar el dedo. Mantener el dedo mantiene la tecla.
3. Multitoque: se puede mantener un botón y tocar otro a la vez.
4. Tocar fuera de los botones sigue funcionando como clic, igual que en la etapa 1.
5. Un botón muestra u oculta la capa completa.
6. Las teclas usan la función de envío de teclado que Moonlight ya usa para teclados físicos (`LiSendKeyboardEvent`). No se escribe código para el PC.

**Diseño**

- **Vista aparte, encima del video.** La capa es una vista propia (`KeyButtonOverlay`) sobre el stream y fuera del zoom con dos dedos. UIKit reparte cada dedo por separado: un dedo que cae en un botón lo recibe el botón, y uno que cae fuera pasa al video. Así sale el multitoque.
- **Solo en modo `Touchscreen`.** En `Touchpad` la capa no se crea y Moonlight queda como el original.
- **El toque pertenece a donde empieza.** Un dedo que empieza en un botón mantiene la tecla hasta levantarse, aunque se deslice fuera del botón, y nunca hace clic. Un dedo que empieza en el video no activa botones.
- **Ubicación, pensada para las franjas de un juego 16:9 en un iPad Air 4 (unos 78 pt cada una):**
  - Abajo a la izquierda: ← ↑ ↓ →.
  - Abajo a la derecha: Ctrl, Space, Enter.
  - Arriba a la derecha: Esc y el botón que muestra u oculta la capa.

  El borde izquierdo queda libre porque el gesto para salir del stream empieza ahí.
- **Teclas como un teclado físico.** Se envían con `LiSendKeyboardEvent` y la misma codificación que `KeyboardSupport` usa para un teclado físico (`0x8000 | código de tecla virtual`). Mientras Ctrl está presionado, las demás teclas llevan el modificador Ctrl.
- **Ninguna tecla pegada.** Se sueltan todas las teclas al perder el foco la app (centro de control, segundo plano), al ocultar la capa y antes de cortar el stream.
- **Un cambio en Moonlight:** `AbsoluteTouchHandler` contaba todos los dedos de la pantalla, incluidos los que están sobre botones. Un dedo en el video con otro en un botón dejaba el clic izquierdo presionado. Ahora cuenta solo los dedos que tocan el video (`touchesForView:` en vez de `allTouches`). Sin la capa, el comportamiento es el mismo de antes.

**Criterios de aceptación**

- [ ] Avanzar texto en una novela visual con Enter o Espacio
- [ ] Navegar el menú de un juego por turnos con las flechas
- [ ] Mantener Ctrl salta texto y se detiene al soltar
- [ ] Ninguna tecla queda pegada al desconectar o al mandar la app a segundo plano
- [ ] La respuesta se siente igual que con un teclado físico conectado al iPad

## Build y distribución

GitHub Actions compila un .ipa sin firmar en un runner macOS y Sideloadly lo firma con tu Apple ID y lo instala en el iPad. No hace falta un Mac propio.

1. **Repo:** [CamiloRC07/moonlight-ios](https://github.com/CamiloRC07/moonlight-ios), fork público de [moonlight-ios](https://github.com/moonlight-stream/moonlight-ios), con sus submódulos (incluye moonlight-common-c). Al ser público cumple la licencia GPLv3 y los minutos de runner macOS no se cobran.
2. **Workflow:** `.github/workflows/build-ipa.yml`. En cada push a `master`, tag `v*` o pull request: `xcodebuild archive` con la firma desactivada, empaquetar el `.app` en `Payload/` y comprimirlo como `.ipa`. También se puede lanzar a mano desde la pestaña Actions.
3. **Salida:** el `.ipa` se publica como artifact del workflow y se conserva 14 días.
4. **Instalación:** Sideloadly en el PC, iPad conectado por cable, firmar con Apple ID.
5. **Primera tarea:** compilar upstream sin cambios e instalarlo. Si esa cadena funciona, todo lo demás es código.

Con un Apple ID gratuito la app deja de abrir a los 7 días y hay que reinstalarla con Sideloadly. Con la cuenta de desarrollador (99 USD al año) dura un año.

## Etapas siguientes

Cada etapa arranca solo cuando la anterior cumple sus criterios.

1. **Etapa 3, perfiles:** el layout y el mapeo salen del código a un archivo JSON por perfil. Selector de perfil al iniciar el stream, duplicar un perfil para reutilizarlo en otro juego, importar y exportar archivos.
2. **Etapa 4, editor en el iPad:** modo edición para agregar, mover, redimensionar y borrar botones, cambiar opacidad y elegir la tecla de cada botón desde una lista.
3. **Etapa 5, mapeo flexible:**
   - Joystick virtual que se traduce a WASD o flechas (4 u 8 direcciones, zona muerta)
   - Combinaciones de teclas (Ctrl+S) y macros
   - Botón de mantener o de alternar (toggle)
   - Rueda del mouse y clic derecho como botones
4. **Etapa 6, pulido:** elegir el perfil automáticamente según el juego que se abre en Apollo.

## Exploraciones

Ideas para probar con un spike, bajo la filosofía "prueba rápido, prueba barato". No son etapas: no tienen criterios de aceptación ni bloquean el plan. Cada una busca responder una pregunta con el menor código posible, y ese código se descarta si la respuesta es no.

### Toque nativo en vez de mouse, para ocultar el cursor

- **Problema:** el cursor de Windows queda visible en el iPad, donde se tocó por última vez. Ni Apollo v0.4.6 ni Moonlight tienen un ajuste para ocultarlo.
- **Idea:** enviar el toque como toque nativo (`LiSendTouchEvent`) en vez de eventos de mouse. Windows esconde el cursor cuando recibe toques.
- **Pregunta a responder:** ¿desaparece el cursor, y los juegos siguen respondiendo al toque igual que al clic?
- **Lo que ya existe:** `moonlight-common-c` trae `LiSendTouchEvent`, Apollo tiene el permiso `Touch Input`, y Moonlight iOS ya envía eventos de lápiz con `LiSendPenEvent` en `StreamView.m`, que sirve de modelo.
- **Riesgo:** cada juego recibe la entrada de otra forma. Un juego sin soporte de toque puede ignorarlo o tratarlo distinto que un clic.
- **Prueba barata:** una variante del modo `Touchscreen` que envíe toque nativo, probada en dos o tres juegos. Si alguno deja de responder, se descarta o queda como opción por juego.

## Godot: cuándo entra

Godot no entra en las etapas 1 a 3. Se evalúa al cerrar la etapa 3, antes de construir el editor. Hasta entonces la capa de botones es nativa (UIKit), porque se conecta directo con el código de Moonlight y no suma un segundo motor gráfico.

Embeberlo es posible: [Godot 4.6 ya compila el motor como librería](https://talks.godotengine.org/godotcon-ams-2026/talk/DQXZZC/) y [SwiftGodotKit](https://github.com/migueldeicaza/swiftgodotkit) lo mete dentro de una app de Swift en iOS.

**Se considera Godot solo si pasa al menos una de estas:**

- El editor o los controles que quieres (joystick con curvas, animaciones, temas visuales) cuestan claramente más en UIKit.
- Quieres diseñar los layouts en el PC con el editor de Godot.

**Prueba antes de adoptarlo (1 a 2 días):** una vista Godot transparente encima del stream. Se adopta solo si cumple todo esto:

- [ ] Compila en el workflow de GitHub Actions
- [ ] El video no pierde fluidez
- [ ] Los toques fuera de los botones llegan al stream
- [ ] La memoria y la batería se mantienen razonables en una sesión de 1 hora

Hay un camino intermedio: usar Godot como herramienta aparte, en el PC, para diseñar perfiles que se exportan como JSON. La app del iPad los lee sin incluir Godot.

## Riesgos y preguntas abiertas

- **Apollo v0.4.6 tiene una falla sin corregir:** [CVE-2026-32253](https://github.com/ClassicOldSong/Apollo/pull/1496) permite que un dispositivo de la misma red sea aceptado como emparejado sin PIN. La corrección está en el código de Apollo desde mayo de 2026, pero no hay versión publicada que la incluya. Mitigación aplicada en el PC: el Wi-Fi de casa está marcado como red privada y la regla de firewall de Apollo vale solo para redes privadas. Si sale una versión nueva de Apollo, actualizar. Alternativa ya corregida que conserva la pantalla virtual: [Vibepollo](https://github.com/Nonary/Vibepollo).
- **Notebook con dos GPU:** el PC tiene Intel UHD y RTX 3060. Si el stream va lento o no arranca, en Apollo fijar `Adapter Name` en la RTX y activar `Headless mode`, como indica su README.
- **Permisos de Apollo:** Apollo da permisos por cliente. El primer cliente emparejado recibe todos; los siguientes solo pueden ver. Si los clics no llegan, revisar que el iPad tenga `Mouse Input` en Apollo; para la etapa 2, también `Keyboard Input`.
- **Gestos en conflicto (etapa 2):** Moonlight ya usa el toque como mouse. Hay que definir qué pasa cuando un toque empieza en un botón y termina fuera.
- **Clic derecho por toque largo:** viene de Moonlight. Si molesta al leer una novela visual con el dedo apoyado, se decide en la etapa 2 si se quita.
- **Teclas y distribución del teclado (etapa 2):** confirmar que el teclado del PC en español no cambie las teclas que llegan al juego.
- **Mantener el fork al día:** poner los cambios en archivos nuevos y tocar lo mínimo del código original, para traer las actualizaciones de Moonlight sin conflictos.
- **Firma gratuita:** reinstalar cada 7 días puede cansar durante el desarrollo.
- **Pregunta abierta:** [VoidLink](https://apps.apple.com/gb/app/id6755103808), otro fork de Moonlight para iOS, ya tiene botones de teclado, layouts y perfiles por juego. Probarlo antes de la etapa 3 para tomar ideas y ver qué le falta.

**Fuentes:** [moonlight-ios](https://github.com/moonlight-stream/moonlight-ios) · [Apollo](https://github.com/ClassicOldSong/Apollo) · [FAQ de Apollo](https://github.com/ClassicOldSong/Apollo/wiki/FAQ) · [VoidLink en App Store](https://apps.apple.com/gb/app/id6755103808) · [LibGodot en GodotCon 2026](https://talks.godotengine.org/godotcon-ams-2026/talk/DQXZZC/) · [SwiftGodotKit](https://github.com/migueldeicaza/swiftgodotkit)
