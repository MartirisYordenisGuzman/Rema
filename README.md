# 📖 Rema — La Palabra viva y recordada

![Swift](https://img.shields.io/badge/Swift-5.9-F05138?logo=swift&logoColor=white)
![SwiftUI](https://img.shields.io/badge/SwiftUI-SwiftData-0A84FF?logo=apple&logoColor=white)
![Plataformas](https://img.shields.io/badge/iPhone%20·%20iPad%20·%20Mac-000000?logo=apple&logoColor=white)
![WidgetKit](https://img.shields.io/badge/WidgetKit-App%20Intents-34C759)

> *Rema* (ῥῆμα) es la palabra hablada: la que se recuerda y se lleva contigo.

**Rema** es una app nativa para leer la Biblia y, sobre todo, **memorizarla de verdad**. Lees, subrayas, eliges un versículo y Rema lo convierte en práctica diaria: huecos que se van ocultando, primeras letras, tarjetas con repetición espaciada y widgets que te lo ponen delante en la pantalla de inicio, de bloqueo o el escritorio del Mac, sin abrir la app.

Construida con **SwiftUI, SwiftData, WidgetKit y App Intents**, con una experiencia de lectura al estilo YouVersion.

## Qué incluye

- **Inicio ("Hoy")**: Versículo del día / versículo fijado con diseño editorial, racha diaria, estadísticas de dominio y acceso rápido a tus temáticas y subrayados recientes.
- **Lector Bíblico híbrido**:
  - Capítulos clave incluidos **offline** en dominio público (`RV1909` y `KJV`).
  - Acceso en línea a los **66 libros y múltiples traducciones** (`RVR1960`, `NVI`, `NTV`, `LBLA`, `DHH`, `ESV`, `NIV`, y catálogo dinámico) con **caché offline automático** al leer.
  - Barra superior estilo YouVersion (`Libro y Capítulo` + `Versión`), ajustes de lectura (`Aa`: tipografía Editorial/Moderna/Suave, tamaño, interlineado y 4 temas: Blanco, Pergamino, Sepia y Noche) y búsqueda.
  - Selección de uno o varios versículos con barra flotante para **subrayar en 6 colores**, **añadir notas**, **copiar/compartir** y **Añadir a Memorizar y Widgets** en un toque.
- **Estudio de Memorización**:
  - Organización por **etiquetas / temáticas** personalizadas con ícono y color (Fe, Paz, Promesas, Sabiduría, Ánimo, Oración, Amor y las que crees).
  - **3 modos de práctica activa**:
    1. **Ocultar palabras** progresivamente (`0% → 25% → 50% → 75% → 100%`) tocando cada hueco para ver pistas.
    2. **Primeras letras**: escribe la inicial de cada palabra para recordar el versículo palabra por palabra.
    3. **Tarjetas de repaso** con calificación de dominio (`Difícil`, `Bien`, `Dominado`) y repetición espaciada.
- **Widgets nativos e interactivos (`RemaWidgets`)**:
  - **Pantalla de inicio (iPhone/iPad) y Escritorio (Mac)**: tamaños Pequeño, Mediano y Grande con botones interactivos (**Siguiente versículo** y **Marcar repasado**) sin abrir la app.
  - **Pantalla de bloqueo (iPhone/iPad)**: formatos Rectangular, En línea (sobre el reloj) y Circular (anillo de dominio).
  - **Configurables por etiqueta/temática**: mantén presionado cualquier widget → *Editar widget* para elegir una temática específica, tema visual, tipografía y frecuencia de rotación (`Cada hora`, `Cada 3 horas`, `Cada 6 horas`, `Cada día`, `Manual`).

## Cómo abrir y ejecutar en Xcode

1. Abre `Rema.xcodeproj` en Xcode.
2. En el selector de destino superior elige **My Mac**, **iPhone** o **iPad** y presiona **Run (⌘R)**.
3. **Para usar Widgets compartidos e iCloud en tus dispositivos físicos**:
   - Selecciona el target **Rema** → *Signing & Capabilities* → elige tu **Team** de Apple Developer.
   - Repite el mismo **Team** en el target **RemaWidgets**.
   - Verifica que el **App Group** (`group.com.rema.bible` o el identificador de tu equipo, actualizándolo también en `Shared/Services/SharedStore.swift`) esté activo en ambos targets.
   - Para activar la sincronización entre MacBook, iPad y iPhone: añade la capability **iCloud → CloudKit** (`iCloud.com.rema.bible`) en el target **Rema** y activa *Sincronización con iCloud* en los **Ajustes** dentro de la app.
