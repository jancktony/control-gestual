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

## iPhone · proyecto preliminar

Abre Brisa.swiftpm en Xcode para macOS con soporte para proyectos de Swift Playgrounds. Configura la firma y un identificador disponible para tu equipo. Se requiere iOS 16 o posterior y una cámara frontal. Este proyecto todavía no se ha compilado en Xcode.

El navegador usa Vision para reconocer la mano. Arriba y abajo desplazan la página. Derecha e izquierda recorren el historial. La captura se detiene al dejar la app. Las páginas HTTPS usan la conexión del navegador. Los gestos se limitan al propio navegador de Brisa.

## Componentes de terceros

El modelo hand_detector.tflite se extrajo de [MediaPipe Hand Landmarker de Google](https://storage.googleapis.com/mediapipe-models/hand_landmarker/hand_landmarker/float16/1/hand_landmarker.task). Consulta la [documentación del modelo](https://ai.google.dev/edge/mediapipe/solutions/vision/hand_landmarker) y [TensorFlow Lite 2.16.1](https://github.com/tensorflow/tensorflow/tree/v2.16.1/tensorflow/lite). Se incluye una copia de la licencia Apache 2.0 de terceros.
