# Guía de recursos: arte, sonido y textos

Esta guía es para quienes van a dibujar, grabar o escribir el contenido de **Mi Alebrije Mágico**. Dice qué hace falta, cómo se llama cada archivo y en qué formato entregarlo. No necesitas saber programar.

- **Nada de esto detiene el desarrollo.** La app usa dibujos provisionales hasta que llegue el arte final. Los dibuja un programa (`make placeholder-art`) con figuras simples, siguiendo las mismas reglas de esta guía: capas separadas, zonas sin huecos ni encimadas y el mismo lienzo. Cada archivo final reemplaza al provisional con el mismo nombre; el programa nunca sobrescribe arte final.
- **Los nombres importan.** La app encuentra cada archivo por su nombre. Usa solo minúsculas sin acentos ni ñ, números y `_`.
- Los nombres marcados con **\*** son propuestas: puedes cambiarlos **antes** de empezar a dibujar. Después ya no, porque los alebrijes guardados dependen de ellos.
- Fuentes: PDF del producto (§3, §5, §6 y §9) y el [formato del catálogo](../architecture/catalog.md) (en inglés). Si algo cambia en el PDF o en el catálogo, hay que actualizar esta guía.

## Resumen

| Recurso | Cantidad | Formato | Prioridad |
|---|---|---|---|
| [Alebrije de muestra](#1-primero-un-alebrije-de-muestra) | 6 dibujos | PNG transparente, 2048 × 2048 | **1. Antes que todo** |
| [Resto de las partes](#2-partes-del-alebrije) | 31 dibujos | PNG transparente, 2048 × 2048 | 2 |
| [Avatares](#avatares-3) | 3 | PNG, 512 × 512 | 2 |
| [Fondos](#fondos-4) | 4 | JPEG o PNG, 1613 × 2796 | 2 |
| [Stickers](#stickers-12) | 12 | PNG transparente, 512 × 512 | 3 |
| [Patrones](#patrones-8) | 8 | PNG transparente sin costuras, 512 × 512 | 3 |
| [Marco, bote de pintura, destello e ícono](#piezas-sueltas-4) | 4 | Ver cada uno | 3 |
| [Sonidos](#4-sonidos) | 17 | WAV | 4 |
| [Textos y decisiones](#5-textos-y-decisiones) | – | Texto | 4 |

## Estilo general

- Proporciones **chibi**: cabeza grande (cerca del 45 % de la altura total), ojos grandes y extremidades cortas.
- Contorno oscuro y grueso, colores planos y sombreado ligero.
- Ambiente de noche de Día de Muertos: azul marino, papel picado, cempasúchil y velas.
- Los colores de la app están en la [tabla de colores](../modules/design-system.md#colors).
- Las imágenes de referencia del documento de concepto (la pantalla de Lingokids y la portada del libro chibi) son solo inspiración. Nada de ellas puede aparecer en la app.
- Todo debe ser original o tener una licencia que permita usarlo en una app comercial.
- Espacio de color: **sRGB**.

## 1. Primero, un alebrije de muestra

**Por favor, hagan esta muestra y envíenla antes de dibujar lo demás.** Pintar por zonas y cambiar de pose es lo más difícil del proyecto. Con la muestra comprobamos que todo encaja, y si hay que corregir algo, se corrige en 6 dibujos y no en 37.

- [ ] `head_jaguar`
- [ ] `body_felino_standing` (de pie)
- [ ] `body_felino_sitting` (sentado)
- [ ] `body_felino_flying` (volando)
- [ ] `wings_monarca`
- [ ] `tail_dragon`

Sigan las reglas de la sección 2.

## 2. Partes del alebrije

El niño combina una cabeza, un cuerpo, unas alas y una cola, y luego pinta cada zona tocándola. Por eso cada dibujo se entrega **separado en capas**, y cada capa es un archivo.

### El lienzo

- PNG transparente de **2048 × 2048 px**. También sirve PDF vectorial con un lienzo cuadrado.
- **Todas las capas de un dibujo usan el mismo lienzo completo.** No recorten los espacios vacíos: así las capas coinciden al encimarlas.
- **Dibujen cada parte a su tamaño final, en proporción con los cuerpos.** La app mueve las partes para unirlas, pero nunca las agranda ni las achica.
- Los alebrijes miran hacia la **derecha**: la cabeza va a la derecha y la cola a la izquierda.
- El alebrije armado, de pie, debe caber completo en el lienzo, con un poco de margen.

### Las capas

Ejemplo con `head_jaguar`, que tiene tres zonas para pintar:

| Archivo | Qué contiene |
|---|---|
| `head_jaguar_line.png` | El contorno oscuro y los detalles que el niño no puede pintar, como ojos, nariz y dientes |
| `head_jaguar_shading.png` | Solo las sombras, en grises sobre fondo transparente. La app las pone encima del color con cerca del 20 % de intensidad |
| `head_jaguar_base.png` | La zona principal, como una silueta rellena de un solo color |
| `head_jaguar_muzzle.png` | La zona del hocico, igual |
| `head_jaguar_ears.png` | La zona de las orejas, igual |

Reglas para las **zonas**:

- Son siluetas sólidas. Su color no importa, porque la app solo usa la forma.
- Las zonas vecinas se tocan **debajo del contorno**, sin huecos y sin encimarse. Si queda un hueco, se verá sin pintar.
- Ninguna zona se sale del contorno.
- Los nombres de las zonas van en inglés, en minúsculas y sin espacios: `base`, `ears`, `belly`.

En los **cuerpos**, el nombre incluye la pose: `body_felino_standing_line.png`, `body_felino_sitting_belly.png`.

### Puntos de unión

Por cada dibujo, entreguen además una imagen de referencia llamada `<nombre>_guia.png`: el dibujo completo con estos puntos marcados y su letra al lado. No se usa en la app; de ahí tomamos las coordenadas.

| Dibujo | Puntos |
|---|---|
| Cabeza | **U**: donde se une al cuerpo |
| Alas | **U**: donde se unen al cuerpo. **G**: el punto alrededor del cual aletean |
| Cola | **U**: donde se une al cuerpo. **G**: el punto alrededor del cual se mece |
| Cuerpo (en cada pose) | **C**: donde va la cabeza. **A**: donde van las alas. **T**: donde va la cola |

Normalmente las alas quedan detrás del cuerpo, y la cabeza y la cola delante. Si un cuerpo necesita otro orden, anótenlo.

Cualquier cabeza debe funcionar con cualquier cuerpo, así que hagan las uniones parecidas en tamaño y prolonguen un poco el dibujo en la unión, para que no queden huecos.

### Las tres poses del cuerpo

- Las tres usan **exactamente las mismas zonas**, para que la pintura pase de una pose a otra.
- El **torso conserva la misma forma**, para que los stickers queden en su lugar.
- Solo se dibuja el cuerpo: la cabeza, las alas y la cola son las mismas en las tres poses.

### Los ojos

La app hace parpadear a los alebrijes, pero el PDF no define cómo dibujarlo. Dejen los **ojos en una capa aparte** en su archivo original. Lo decidimos al probar la muestra.

### Lista de partes

Las zonas marcadas con \* son sugerencias. Pueden cambiarlas respetando la cantidad que pide el PDF.

**Cabezas (8), de 2 a 3 zonas**

- [ ] `head_jaguar`: `base`, `muzzle`, `ears` *(muestra)*
- [ ] `head_xolo` (xoloitzcuintle): `base`, `ears`
- [ ] `head_gato`\*: `base`, `muzzle`\*, `ears`\*
- [ ] `head_dragon`\*: `base`, `horns`\*
- [ ] `head_buho`\*: `base`, `face`\*, `beak`\*
- [ ] `head_conejo`\*: `base`, `ears`\*
- [ ] `head_ajolote`\*: `base`, `gills`\*
- [ ] `head_venado`\*: `base`, `antlers`\*, `ears`\*

**Cuerpos (6, cada uno en 3 poses = 18 dibujos), de 3 a 4 zonas**

- [ ] `body_felino`: `base`, `belly`, `legs`, `spots` *(muestra)*
- [ ] `body_perro`\*: `base`, `belly`\*, `legs`\*
- [ ] `body_lagarto`\*: `base`, `belly`\*, `legs`\*, `spikes`\*
- [ ] `body_ave`: `base`, `belly`, `legs`
- [ ] `body_conejo`\*: `base`, `belly`\*, `legs`\*
- [ ] `body_ajolote`\*: `base`, `belly`\*, `legs`\*

**Alas (5), de 2 a 3 zonas**

- [ ] `wings_aguila`\*: `base`, `tips`\*
- [ ] `wings_monarca`: `base`, `spots` *(muestra)*
- [ ] `wings_murcielago`\*: `base`, `membrane`\*
- [ ] `wings_colibri`\*: `base`, `tips`\*
- [ ] `wings_dragon`\*: `base`, `membrane`\*

**Colas (6), 2 zonas**

- [ ] `tail_dragon`: `base`, `tip` *(muestra)*
- [ ] `tail_pez`\*: `base`, `fin`\*
- [ ] `tail_serpiente`\*: `base`, `rings`\*
- [ ] `tail_pavo_real`\*: `base`, `eyes`\*
- [ ] `tail_felino`\*: `base`, `tip`\*
- [ ] `tail_esponjada`\*: `base`, `tip`\*

## 3. Otras imágenes

### Avatares (3)

PNG de 512 × 512 px. Se muestran dentro de un círculo: dejen lo importante lejos de las esquinas.

- [ ] `avatar_calaverita`: calaverita de azúcar
- [ ] `avatar_cempasuchil`: flor de cempasúchil
- [ ] `avatar_xolo`: perrito xoloitzcuintle (Xólotl)

### Fondos (4)

JPEG de máxima calidad o PNG, vertical, de **1613 × 2796 px**.

- Lo importante va en los **1290 px centrales**. Los lados solo se ven en el iPad.
- Dejen el suelo despejado al centro: ahí se para el alebrije. Indiquen a qué altura está el suelo.
- Las fotos que toman los niños muestran el escenario en proporción 3:4, así que no pongan detalles indispensables hasta arriba ni hasta abajo.
- No incluyan alebrijes, textos ni botones.

- [ ] `scene_ofrenda`: altar con cempasúchil, velas, pan de muerto y papel picado. También se usa en la pantalla «¡Listo para la Ofrenda!»
- [ ] `scene_panteon`: panteón de noche
- [ ] `scene_plaza`\*: plaza del pueblo
- [ ] `scene_campo`\*: campo de cempasúchil

### Stickers (12)

PNG transparente, a todo color, de 512 × 512 px (el PDF pide 256 como mínimo; a 512 se ven bien al agrandarlos).

- [ ] `sticker_cempasuchil`
- [ ] `sticker_rosa`\*
- [ ] `sticker_margarita`\*
- [ ] `sticker_terciopelo`\*: flor de terciopelo
- [ ] `sticker_calaverita`
- [ ] `sticker_corazon`\*
- [ ] `sticker_estrella`\*
- [ ] `sticker_vela`\*
- [ ] `sticker_mariposa`\*: mariposa monarca
- [ ] `sticker_sol`\*
- [ ] `sticker_luna`\*
- [ ] `sticker_papel_picado`\*: mini papel picado

### Patrones (8)

PNG transparente de 512 × 512 px, de **un solo color** (la app lo cambia). Deben repetirse **sin costuras**: el borde derecho continúa en el izquierdo y el de abajo en el de arriba.

- [ ] `pattern_puntos`
- [ ] `pattern_rayas`
- [ ] `pattern_zigzag`\*
- [ ] `pattern_grecas`\*
- [ ] `pattern_espirales`\*
- [ ] `pattern_estrellas`\*
- [ ] `pattern_calaveritas`\*
- [ ] `pattern_florecitas`\*

### Piezas sueltas (4)

- [ ] `postcard_frame`\*: marco de postal blanco para las fotos. PNG de 1080 × 1440 px, con la ventana transparente y espacio abajo para el nombre y la fecha («Chimali · 4 dic 2026»). No escriban el texto: lo pone la app
- [ ] `paint_pot`\*: un bote de pintura en grises. PNG transparente de 512 × 512 px. De este salen los 12 colores
- [ ] `sparkle`\*: un destello blanco para los efectos de brillo. PNG transparente de 256 × 256 px
- [ ] `AppIcon`: cabeza de alebrije chibi sobre fondo de noche. PNG de 1024 × 1024 px, **sin transparencia y sin esquinas redondeadas** (las redondea Apple)

Los 12 colores de pintura son: rosa mexicano, naranja cempasúchil, amarillo, verde, turquesa, azul añil, morado, rojo, café, negro, blanco y dorado. Si quieren definir los tonos exactos, envíen sus códigos hexadecimales; si no, los proponemos nosotros.

## 4. Sonidos

Entreguen archivos **WAV**. Nosotros los convertimos y ajustamos el volumen. Deben ser originales o libres de regalías; guarden el comprobante de la licencia.

**Música (2):** de 60 a 90 segundos, que se repita sin que se note el corte.

- [ ] `menu`: menús, estilo son jarocho o marimba
- [ ] `play`: pantalla ¡A Jugar!

**Efectos (15):** cortos y amables, nunca bruscos.

| | Archivo | Cuándo suena |
|---|---|---|
| ☐ | `pop` | Tocar un botón |
| ☐ | `select`\* | Elegir una parte |
| ☐ | `splash` | Pintar una zona |
| ☐ | `brush`\* | Pincel |
| ☐ | `sparkle` | Agregar brillo o cambiar una parte |
| ☐ | `stamp` | Poner un sticker |
| ☐ | `trash`\* | Tirar un sticker a la basura |
| ☐ | `undo`\* | Deshacer |
| ☐ | `whoosh`\* | Cambiar de pose |
| ☐ | `jump`\* | El alebrije brinca |
| ☐ | `spin`\* | El alebrije gira |
| ☐ | `giggle`\* | El alebrije se ríe |
| ☐ | `shutter` | Tomar una foto |
| ☐ | `fanfare` | Terminar o guardar un alebrije |
| ☐ | `error`\* | Algo no se pudo hacer; muy suave |

## 5. Textos y decisiones

- [ ] **10 datos más para «¿Sabías que…?»** (ya hay 10 de 20 en el PDF §9). Máximo 20 palabras, escritos para niños de 8 años.
- [ ] **Revisión cultural de los 20 datos.** Es obligatoria antes de publicar.
- [ ] **10 nombres más para el dado** (ya hay 20 de 30 en el PDF §9). Máximo 15 letras.
- [ ] **Revisar las palabras bloqueadas** en [`blocked-words.txt`](../../MiAlebrije/Resources/blocked-words.txt). Es un borrador; lo revisan quien dirige el producto y la asesoría cultural.
- [ ] **Antes de publicar:** cuenta de Apple Developer, identificador final de la app, dirección web de la política de privacidad y créditos (ilustración, música y asesoría cultural).

## 6. Lo que no hace falta hacer

- **Miniaturas** (`thumb_…`): las generamos a partir del arte final.
- **Personaje de la pantalla de carga:** puede armarse con las mismas partes.
- **Altar de «¡Listo para la Ofrenda!»:** reutiliza `scene_ofrenda`.
- **Íconos de los botones, fantasmita, papel picado y confeti:** se dibujan con código o con íconos de Apple.

El PDF también describe unos 24 íconos con acabado brillante y 5 poses del fantasmita (feliz, pensando, sorprendido, señalando y pintando). Son **opcionales**: si el equipo prefiere ese estilo, avísennos antes de dibujarlos para definir el formato.

## 7. Cómo entregar

1. Una carpeta por tipo: `heads`, `bodies`, `wings`, `tails`, `avatars`, `scenes`, `stickers`, `patterns`, `otros`, `sonidos`.
2. Incluyan también los archivos originales con capas (Procreate, Photoshop, Illustrator u otro), por si hay que corregir algo.
3. **No los agreguen directamente al repositorio.** Avisen dónde está la carpeta: primero revisamos nombres, tamaños y huecos, y luego los integramos a la app.

Antes de entregar, revisen:

- [ ] Los nombres son idénticos a los de esta guía.
- [ ] El tamaño es correcto y ninguna capa está recortada.
- [ ] El fondo es transparente donde se pide.
- [ ] Al encimar las capas no hay huecos entre zonas.
- [ ] Cada parte incluye su imagen `_guia`.
