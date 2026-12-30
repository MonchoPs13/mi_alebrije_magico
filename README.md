# Mi Alebrije Mágico

App nativa para iOS/iPadOS (Swift, SwiftUI, SwiftData) en la que niñas y niños de 8 a 12 años arman, decoran, nombran y juegan con su propio alebrije, mientras aprenden sobre los alebrijes y las tradiciones del Día de Muertos. Funciona completamente sin conexión, no recopila datos y está pensada para la categoría Niños del App Store.

> La documentación técnica (`docs/`, `SPEC*.md`) y el código están en inglés; los textos de la app están en español (es-MX).

## Por dónde empezar

| Quieres… | Lee |
|---|---|
| Entender el producto | [`Mi Alebrije Mágico — iOS Product & Technical Specification (v2).pdf`](<Mi Alebrije Mágico — iOS Product & Technical Specification (v2).pdf>) |
| Entender cómo está organizado el código | [`docs/README.md`](docs/README.md) y la [vista general de la arquitectura](docs/architecture/overview.md) |
| Conocer las reglas de ingeniería (estructura, estilo, pruebas, límites) | [`SPEC.md`](SPEC.md) |
| Ver qué se está construyendo ahora | [`tasks/todo.md`](tasks/todo.md) |
| Crear el arte, los sonidos o los textos de la app | [Guía de recursos](docs/guides/guia-de-recursos.md) (en español) |
| Agregar partes, colores, stickers o datos curiosos | [Guía para agregar contenido al catálogo](docs/guides/add-catalog-content.md) |
| Agregar o cambiar un texto de la app | [Guía para agregar textos](docs/guides/add-a-string.md) (en inglés) |

## Inicio rápido

**Linux** (solo la lógica central): instala un toolchain de Swift 6 ([guía de instalación](docs/guides/setup-linux.md)) y luego:

```bash
make core-test       # pruebas de AlebrijeCore
make core-coverage   # pruebas con cobertura (mínimo 90 %)
make lint            # reglas de formato y documentación
make catalog-check   # revisa catalog.json, sus imágenes y textos
```

**macOS** (la app completa): Xcode 16 o posterior y `brew install xcodegen`; luego `make build` y `make test`. `make help` muestra todos los comandos.

**Sin Mac**: GitHub Actions compila y prueba la app en Macs en la nube ([cómo usarlo](docs/guides/setup-mac.md#6-no-mac-use-githubs)). Se ejecuta solo después de cada push a `main` que cambie la app, y prueba el iPhone SE y el iPad mini al mismo tiempo. Como el repositorio es público, los minutos son gratis. También se puede iniciar a mano con `gh workflow run mac.yml`.

## Estructura del repositorio

```
Packages/AlebrijeCore/   reglas que solo usan Foundation, probadas en Linux
MiAlebrije/              el target de la app iOS (se crea en el módulo design-system)
docs/                    arquitectura, documentación por módulo, guías, ADRs, QA
scripts/                 herramientas de desarrollo (verificación de cobertura)
SPEC.md, SPEC-*.md       especificaciones de ingeniería (SPEC.md §2 lista los módulos)
tasks/                   plan y lista de tareas actuales
```

## Estado

| Módulo | Estado |
|---|---|
| `core-domain` (modelo, catálogo, edición y deshacer, navegación, nombres, control parental) | ✅ Terminado: 170 pruebas, 97.8 % de cobertura |
| `design-system` (colores, proyecto de Xcode, componentes) | ✅ Terminado: pasa todas sus pruebas en iPhone y iPad (falta la revisión manual en un simulador) |
| `rendering` (dibujar el alebrije, poses, brillos, toques, exportar imágenes) | ✅ Terminado: probado en iPhone y iPad, capturas revisadas |
| `persistence` (perfiles, alebrijes y fotos guardados en el dispositivo) | ✅ Terminado: sus pruebas pasan en Linux y en la Mac de GitHub (iPhone y iPad) |
| `profiles-gallery` (pantalla de carga, perfiles sin contraseña, modo invitado, galería con seleccionar, editar y borrar) | ✅ Terminado: sus pruebas pasan en iPhone y iPad y las capturas están revisadas |
| `builder` (armar el alebrije en la pantalla 4: cabeza, cuerpo, alas y cola, con Sorpresa) | ✅ Terminado: sus pruebas pasan en iPhone y iPad y las capturas están revisadas |
| `decorator` (decorar en la pantalla 5: pintar, patrones, brillo y flores, con deshacer y VoiceOver) | 🔍 Construido: falta tu revisión de las capturas |
| `ofrenda` → `play-photos` → `parental` → `release-polish` | Pendiente |
