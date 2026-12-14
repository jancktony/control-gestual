# Brisa · Control gestual

Versión experimental para desplazarse con la palma delante de la cámara frontal. La manito semitransparente aparece en el borde derecho cuando el detector reconoce la mano. La cámara puede seguir encendida cuando desaparece el icono.

## Android 8 o posterior

[Descargar APK de prueba](https://github.com/jancktony/control-gestual/raw/refs/heads/main/descargas/Brisa.apk) · [Verificar SHA-256](descargas/SHA256SUMS)

1. Instala el APK de prueba y abre **Practicar sin controlar otras apps**. Concede cámara y avisos. Usa buena luz, muestra la palma y espera la confirmación.
2. Mueve la mano en vertical u horizontal. Retírala antes de repetir. Hay una pausa de 900 ms entre acciones. Ajusta el recorrido mínimo si se activa sin querer.
3. Para controlar otras apps, elige solo las necesarias y activa **Brisa · Deslizar** en Accesibilidad. Android puede restringir el acceso a servicios instalados fuera de la tienda. Comprueba que confías en la compilación antes de conceder permisos.
4. Pulsa **Activar gestos** y abre una app elegida. Brisa envía un deslizamiento desde la zona central en la dirección de tu mano. El resultado depende de cada pantalla. Evita apps sensibles porque son posibles los falsos positivos.
5. Detén la sesión desde la notificación o la pantalla principal. El mosaico opcional de ajustes rápidos abre Brisa o detiene la sesión en curso.

El servicio usa eventos de cambio de ventana y el nombre del paquete para decidir cuándo activar la cámara. No solicita leer el contenido de las ventanas. El reconocimiento es local, sin guardar fotogramas ni solicitar acceso a Internet. El cambio de app depende de los eventos que entregue Android y puede fallar en multiventana o con capas superpuestas.

### Ahorro y pruebas

En espera dentro de una app elegida se analiza una imagen cada 500 ms. Tras detectar la mano se reduce el intervalo a 83 ms. La frecuencia de captura depende del dispositivo. Se solicita cerrar la cámara al salir de una app elegida. La sesión termina al apagar la pantalla o después de dos minutos sin deslizamientos. No es una función del sistema operativo.

Pendiente de validación en equipos físicos. Comparar sesiones con igual brillo, red y contenido, primero con Brisa apagada y después con gestos activos. Medir energía y temperatura con Android Studio Power Profiler en un teléfono compatible. Comprobar también el indicador de privacidad al cambiar de app, bloquear el móvil y agotar el tiempo de inactividad.

### Compilar en Linux

Se necesitan JDK 17 o 21, Android SDK Platform 35 y Build Tools 35.0.0, curl, zip y unzip. Configura ANDROID_HOME. El script descarga TensorFlow Lite desde Maven Central y genera una clave temporal de prueba. Para actualizar una instalación local usa la misma clave de pruebas con KEYSTORE. No uses esa clave para distribución comercial.

```sh
cd android
bash build.sh
mkdir -p /tmp/brisa-tests
javac -d /tmp/brisa-tests src/Anchors.java src/Motion.java src/Eco.java tests/Check.java
java -ea -cp /tmp/brisa-tests co.brisa.manos.Check
```

## iPhone · Brisa 0.2

[Descargar Brisa.ipa para LiveContainer](https://github.com/jancktony/control-gestual/releases/download/brisa-ios-v0.2.0/Brisa.ipa) · [Versión y suma SHA-256](https://github.com/jancktony/control-gestual/releases/tag/brisa-ios-v0.2.0)

1. Descarga el IPA desde Safari y guárdalo en Archivos. En LiveContainer elige Apps → + y selecciona el archivo. Es una compilación arm64 sin firma de distribución para iOS 16 o posterior. Abrir el archivo en Safari por sí solo no instala la aplicación.
2. Abre Brisa en vertical. Cierra la guía con **Listo**, pulsa **Activar gestos** y permite la cámara frontal. Si el permiso interrumpe la sesión, vuelve a pulsar **Activar gestos**. En LiveContainer el permiso puede aparecer a nombre del contenedor y compartirse con otras apps alojadas. Usa solo apps de confianza.
3. Muestra una palma abierta con buena luz y espera la manito. Sube la mano para avanzar y bájala para volver. Desplázala a la izquierda para pasar al destino siguiente o a la derecha para regresar. Retira la mano antes de repetir. También puedes deslizar con el dedo.
4. Pulsa **Web**, escribe una dirección HTTPS y activa los gestos. Los movimientos verticales desplazan la página principal y los horizontales recorren el historial. Puede haber páginas con desplazamiento interno que no respondan. Al volver a Lectura se cierra la página abierta.
5. Ajustes permite cambiar el recorrido mínimo, ocultar el indicador y configurar la pausa de dos minutos sin gestos. La app se detiene al ir a segundo plano. **Detener** apaga la cámara.

Las doce páginas ilustradas de Rutas de Colombia funcionan sin conexión. Vision procesa la mano en el dispositivo. Brisa no guarda ni sube imágenes de la cámara. El navegador sí usa internet. El reconocimiento se limita al interior de Brisa y no controla otras aplicaciones de iOS.

El modo eco reduce el análisis en espera a dos imágenes por segundo y solicita 12 fps de captura si la cámara lo admite. El ahorro real, el permiso de cámara dentro de LiveContainer y el reconocimiento en iPhone físico están pendientes de prueba.

### Compilar en macOS

Con Xcode y su SDK para iPhone instalados, ejecuta `bash ios/build.sh` desde la raíz. El script ejecuta pruebas de movimiento y navegación, compila Swift para arm64 y verifica el paquete. También puedes abrir Brisa.swiftpm en Xcode para configurar tu propia firma. El flujo de GitHub Actions admite compilación manual y publica una versión preliminar para etiquetas que comienzan por brisa-ios-v.

## Componentes de terceros

El modelo hand_detector.tflite se extrajo de [MediaPipe Hand Landmarker de Google](https://storage.googleapis.com/mediapipe-models/hand_landmarker/hand_landmarker/float16/1/hand_landmarker.task). Consulta la [documentación del modelo](https://ai.google.dev/edge/mediapipe/solutions/vision/hand_landmarker) y [TensorFlow Lite 2.16.1](https://github.com/tensorflow/tensorflow/tree/v2.16.1/tensorflow/lite). Se incluye una copia de la licencia Apache 2.0 de terceros.
