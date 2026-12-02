# RetroQuiz: Aventura Multiverso

RetroQuiz es un juego de trivia educativa para Android. El objetivo es recorrer
seis mundos de temática espacial, practicar con preguntas de seis disciplinas
y alcanzar el reconocimiento Polímata al completar el Núcleo del Universo.
Cada cuenta conserva sus mejores récords y puede repasar los mundos completados.

## Tecnologías y estructura

El cliente usa Flutter, Dart y Material 3. Supabase Auth gestiona cuentas y
sesiones, PostgreSQL guarda el banco y los récords, y Supabase Storage guarda
los avatares privados. Rive reproduce el robot de login, `app_links` recibe el
enlace de recuperación en Android y `shared_preferences` guarda el historial
local de preguntas vistas.

| Ruta | Contenido |
| --- | --- |
| `lib/main.dart` | Inicialización de Supabase, tema y recepción del enlace de recuperación |
| `lib/screens/` y `lib/widgets/` | Bienvenida, autenticación, mapa, cuestionario, resultados, victoria y avatar |
| `lib/models/` | Mundo, pregunta, progreso y modo de juego |
| `lib/data/` | Banco oficial local y selección de preguntas |
| `lib/services/` | Autenticación, avatar, banco remoto, progreso e historial local |
| `assets/` | Animación Rive del login |
| `supabase/migrations/` | SQL versionado del 004 al 009 |
| `test/` y `tool/` | Pruebas automatizadas y comprobación del banco SQL |

La [auditoría y guía de validación final](docs/validacion-final.md) relaciona
los requisitos con las pruebas y organiza la comprobación en el Pixel 10.

## Alcance actual

- Bienvenida y login con robot Rive (`robot_login_machine`, entrada `is_hands_up`
  al enfocar la contraseña), opción de mostrar/ocultar contraseña y formulario
  disponible incluso si falla la animación.
- Registro con validación de correo, contraseña segura y confirmación.
- **Comenzar aventura** reutiliza una sesión vigente de Supabase y abre el
  mapa. Sin una sesión vigente, abre el login. El mapa permite **Cerrar sesión**.
- Registro con ojos independientes para ambas contraseñas. Sin sesión, abre una
  pantalla de confirmación que reemplaza el registro y permite volver al login.
- Vista previa identificada como **demostración**. No crea una sesión ni guarda
  progreso. Si el SDK conserva una sesión anterior, este botón solo abre la demo
  y no modifica esa sesión. La demo tampoco consulta ni permite cambiar avatares.
- Avatar privado para cuentas autenticadas. Acepta JPG y PNG de hasta 2 MB.
- Los seis mundos comparten el cuestionario, la pantalla de resultados y el
  banco de 180 preguntas de seis categorías.
- El total acumulado suma el mejor récord de cada mundo. Una expedición
  terminada cuenta como completada, incluso con 0 aciertos.
- Reino Arcoíris requiere completar Planeta Volcánico y acumular 700 puntos.
  El mapa muestra los mundos bloqueados, disponibles y completados.
- Pantalla de victoria y reconocimiento Polímata por cuenta.
- Repaso de mundos completados, con resultados educativos y sin modificar el progreso.
- Recuperación de contraseña en Android con enlace y PKCE.

Consulta las [reglas de progresión](#mundos-y-progresión) y la
[validación del noveno avance](#noveno-avance-de-ciudad-neón-y-núcleo-del-universo).

## Mundos y progresión

| Orden | Mundo | ID | Preguntas | Puntos para entrar | Puntuación máxima | Cuestionario |
| ---: | --- | --- | ---: | ---: | ---: | --- |
| 1 | Planeta Volcánico | `volcanic` | 10 | 0 | 1000 | Jugable |
| 2 | Reino Arcoíris | `rainbow` | 10 | 700 | 1000 | Jugable |
| 3 | Planeta Glacial | `glacial` | 10 | 1500 | 1000 | Jugable |
| 4 | Selva Cósmica | `cosmic` | 10 | 2300 | 1000 | Jugable |
| 5 | Ciudad Neón | `neon` | 10 | 3200 | 1000 | Jugable |
| 6 | Núcleo del Universo | `core` | 20 | 4200 | 2000 | Jugable |

La aventura completa contempla 70 preguntas y un máximo de 7000 puntos. Cada
acierto da 100 puntos. A partir del segundo mundo se debe completar el anterior y
alcanzar el umbral acumulado. El mapa consulta los récords en una sola petición,
suma el mejor resultado de cada mundo y recarga el total al regresar de la
partida. Los puntos se conservan al desbloquear mundos. Glacial requiere
completar Arcoíris y llegar a 1500 puntos. Selva requiere completar Glacial y
llegar a 2300. Ciudad Neón requiere completar Selva y llegar a 3200. Núcleo del
Universo requiere completar Neón y llegar a 4200. Cada intento permite mejorar
el récord del mundo y solo la diferencia incrementa el total.

`World` reúne el ID, el orden, la ambientación, la cantidad de preguntas, el
umbral y la disponibilidad. `QuizScreen` usa ese modelo para configurar la
partida y `QuizResultScreen` usa el mismo mundo para identificar el resultado.
El servidor devuelve el récord anterior y el guardado. En la demostración,
solo se abre Planeta Volcánico y se usa el banco local.

### Modo repaso

En cada tarjeta completada de la aventura, **Mejorar récord** inicia un intento
puntuable y **Repasar mundo** inicia una práctica. Ambos usan el cuestionario,
las cuatro opciones y la retroalimentación del mundo. El repaso muestra
**MODO REPASO — Sin puntos adicionales** y termina con el total de preguntas,
los aciertos y los errores. Desde ahí puedes **Repasar de nuevo** o **Volver
al mapa**.

| Modalidad | Preguntas | Efecto en la aventura |
| --- | --- | --- |
| Intento puntuable | 10 por mundo y 20 en Núcleo | 100 puntos por acierto. Supabase conserva el máximo por mundo. Un Núcleo guardado permite ver la victoria |
| Repaso | 10 por mundo y 20 en Núcleo | Resultados educativos. Récords, total, desbloqueos y Polímata permanecen intactos |
| Demostración | 10 en Volcánico | Vista previa local con puntos ilustrativos y sin acceso al progreso de cuenta |

El mapa exige una sesión vigente, un mundo desbloqueado y un registro de
finalización de la cuenta actual. El cuestionario vuelve a comprobar la cuenta
al cargar, responder o avanzar. La pantalla de resultados de repaso recibe los
conteos y solo el modo aventura puede iniciar el guardado puntuable o abrir
la victoria. Volver al mapa desde el repaso reutiliza el progreso que ya se mostró.

Desde este avance, la instalación guarda los IDs oficiales de tres dígitos
de las preguntas presentadas en partidas autenticadas. Conserva un conjunto por
identificador de cuenta, compartido entre los seis mundos. Las preguntas de
partidas abandonadas cuentan desde que se muestran, aunque queden sin responder.
Las preguntas pendientes de la selección y la demostración quedan fuera del
historial. Si se cierra la app antes de que se complete una escritura local,
esa pregunta podría volver a aparecer.

Cada repaso selecciona al azar primero entre las preguntas sin registrar y
completa con preguntas vistas cuando quedan menos de 10 o 20 nuevas. La lista
procura alternar categorías según la disponibilidad y cada ID aparece una sola
vez por partida. Las selecciones puntuables conservan la mezcla habitual.

El historial persiste al reiniciar y al cambiar de cuenta en la misma
instalación. No contiene credenciales y no se sincroniza con Supabase. Borrar
los datos de la app lo elimina. Los intentos previos al avance 10 carecen de
historial recuperable. Si falla el almacenamiento local, el repaso sigue
disponible con el historial accesible en ese momento.

### Banco oficial

La fuente de la aplicación es
[`lib/data/official_questions.dart`](lib/data/official_questions.dart). Cada
`Question` contiene un ID de tres dígitos, categoría, enunciado, cuatro
opciones y el índice de la respuesta correcta. Las partidas autenticadas
consultan `public.question_bank` en una petición. La vista reúne las seis
tablas especificadas en la portada del PDF.

| Categoría | IDs | Números impresos incorporados | Preguntas | Tabla |
| --- | --- | --- | ---: | --- |
| Música | 001–030 | 1–30 | 30 | `questions_music` |
| Videojuegos | 031–060 | 145–174 | 30 | `questions_gaming` |
| Cine | 061–090 | 37–66 | 30 | `questions_cinema` |
| Historia | 091–120 | 109–138 | 30 | `questions_history` |
| Ciencias | 121–150 | 73–102 | 30 | `questions_science` |
| Geografía | 151–180 | 103–132 | 30 | `questions_geography` |

`selectGameQuestions` agrupa y mezcla las preguntas por categoría. Por ronda,
mezcla el orden de categorías y toma una pregunta de cada grupo. Al comenzar
otra ronda evita repetir la última categoría si hay otra disponible. Baraja
una copia de las opciones y vuelve a localizar la respuesta correcta. En 10
preguntas aparecen una o dos de cada categoría. En 20 aparecen tres o cuatro.
Entre partidas se pueden volver a seleccionar preguntas ya vistas.

La extracción de las 27 páginas comprobó el texto de **Correcta** contra la
opción indicada, las tres letras de **Incorrectas**, la unicidad de los
enunciados y los rangos. Se unieron cortes de línea, se normalizaron espacios
y se convirtieron ligaduras tipográficas a sus letras. Se repitió la extracción
en modo texto y se cotejaron los 180 registros con Dart y PostgreSQL, campo
por campo. Las 24 preguntas anteriores correspondían a temas y respuestas
presentes en el PDF. Ocho enunciados coincidían literalmente. El banco nuevo
tomó la redacción y las opciones de la fuente oficial.

Los números impresos dentro de las secciones se superponen. Con autorización
del autor, se asignaron los IDs según el rango de la portada y el orden de
cada sección. Historia tenía 31 entradas y se omitió la 139 impresa (Space
Invaders). En la 039, impresa como 153, se recuperó «Electronic Arts» de la
versión anterior como opción D porque C y D decían «Valve». Se conservó
«id Software» como respuesta correcta. Otras observaciones para revisión
editorial conservan el enunciado y la clave originales.

| ID de la app | Número impreso | Observación |
| --- | ---: | --- |
| 015 | 15 | El enunciado atribuye el Óscar de Billie Eilish a «Bad Guy». La Academia registra «No Time to Die» y «What Was I Made For?». [Academia 2022](https://www.oscars.org/oscars/ceremonies/2022) · [Academia 2024](https://www.oscars.org/oscars/ceremonies/2024) |
| 022 | 22 | El enunciado habla de la primera mujer latina y del primer lugar del Hot 100. La clave indica a Peso Pluma y la canción llegó al número 4 de ese listado. [Billboard Music Awards](https://www.youtube.com/watch?v=3KkylhMEn94) · [Historial de la lista](https://www.chartvault.fm/song/41585/ella-baila-sola-eslabon-armado-x-peso-pluma) |
| 045 | 159 | La pista del caparazón azul apunta a Mario Kart 64. El enunciado nombra Super Mario Kart. [Manual de Nintendo](https://www.nintendo.com/eu/media/downloads/games_8/emanuals/nintendo_8/Manual_Nintendo64_MarioKart64_EN.pdf) |
| 088 | 64 | El verbo «interpreta» apunta a un intérprete. Las opciones son personajes y la clave marca a Leeloo. |
| 089 | 65 | La pregunta de Michael Knight se refiere a una serie de televisión incluida en Cine. |
| 129 | 81 | La pregunta usa una atribución singular. Wallace desarrolló una explicación similar de forma independiente. [Smithsonian Libraries](https://www.sil.si.edu/ondisplay/heraldsofscience/heralds_books.cfm?category=zoology) |
| 137 | 89 | El primer borrador del genoma humano se anunció en 2000. La publicación y el análisis inicial datan de 2001. [Cronología del NHGRI](https://www.genome.gov/human-genome-project/timeline) |
| 150 | 102 | El enunciado dice que Webb sustituyó a Hubble en 2021. La NASA describe operaciones simultáneas con capacidades diferentes. [NASA](https://science.nasa.gov/mission/hubble/overview/faqs/) |
| 151 | 103 | La clave marca Amazonas. El resultado depende de la definición de la fuente y la desembocadura. [Guinness World Records](https://www.guinnessworldrecords.com/world-records/longest-river) |

El [generador SQL](tool/generate_question_migration.dart) lee la lista Dart y
genera `007_question_bank.sql`. Usa este comando para comprobar la coincidencia
entre ambos archivos.

```powershell
dart run tool/generate_question_migration.dart --check
```

### Aplicar las migraciones del séptimo avance

1. Selecciona el proyecto Supabase existente y abre **SQL Editor > New query**
   con el rol `postgres`. Verifica que las migraciones 004 y 005 ya se aplicaron.
   Ejecuta las consultas de lectura de abajo antes de cambiar el esquema y
   guarda el resultado de tu cuenta para compararlo después.
2. Abre [006_multi_world_progress.sql](supabase/migrations/006_multi_world_progress.sql)
   en VS Code. Copia todo el archivo, de `begin;` a `commit;`, al SQL Editor y
   pulsa **Run**. Comprueba que la ejecución termine correctamente.
3. En una consulta nueva, repite con
   [007_question_bank.sql](supabase/migrations/007_question_bank.sql). Si alguna
   tabla de preguntas o la vista ya existe en ese proyecto, revisa su esquema
   y contenido antes de aplicar 007. La migración crea las tablas y la vista
   con sus permisos en una transacción.
4. Ejecuta de nuevo las consultas de verificación. La fila volcánica y el objeto
   del avatar deben coincidir con los datos que anotaste antes del paso 2.
   En el banco deben aparecer seis filas de conteo con 30 preguntas cada una.

```sql
-- Consulta previa para confirmar los objetos del proyecto.
select name, to_regclass('public.' || name) as objeto
from (values ('world_progress'), ('question_bank'), ('questions_music'),
             ('questions_gaming'), ('questions_cinema'), ('questions_history'),
             ('questions_science'), ('questions_geography')) as names(name);

-- Obtén tu UUID en Authentication > Users y sustituye el UUID de ejemplo.
select world_id, best_score, completed
from public.world_progress
where user_id = '00000000-0000-0000-0000-000000000000'::uuid
order by world_id;

select coalesce(sum(best_score), 0) as puntos_acumulados
from public.world_progress
where user_id = '00000000-0000-0000-0000-000000000000'::uuid;

select id, public, file_size_limit, allowed_mime_types
from storage.buckets where id = 'player-avatars';

select bucket_id, name, updated_at
from storage.objects
where bucket_id = 'player-avatars'
  and name = '00000000-0000-0000-0000-000000000000/avatar';

-- Ejecuta después de aplicar 007.
select category, count(*) as preguntas, min(id) as primero, max(id) as ultimo
from public.question_bank
group by category
order by min(id);

select
  has_table_privilege('authenticated', 'public.world_progress', 'SELECT') as leer_progreso,
  has_table_privilege('authenticated', 'public.world_progress', 'UPDATE') as editar_progreso,
  has_function_privilege('authenticated', 'public.complete_world(text, integer)', 'EXECUTE') as guardar,
  has_table_privilege('authenticated', 'public.question_bank', 'SELECT') as leer_banco,
  has_table_privilege('anon', 'public.question_bank', 'SELECT') as leer_banco_anon;
```

Los permisos esperados de la última consulta son `true, false, true, true,
false`. SQL Editor con rol `postgres` tiene acceso administrativo. Comprueba
la separación real de cuentas desde la aplicación con dos usuarios.

006 conserva la tabla y su clave primaria `(user_id, world_id)`, amplía los
identificadores admitidos y valida los límites de puntuación. La RPC
`complete_world` usa `auth.uid()`, verifica el mundo anterior y el total,
serializa por cuenta y aplica `greatest` en el guardado. La RPC original
`complete_volcanic_world` llama a esa misma lógica. RLS permite leer el progreso
propio y solo la RPC puede escribir con la cuenta autenticada. El cliente
calcula los aciertos, por lo que un resultado dentro del rango puede enviarse
sin que el servidor pueda demostrar que se respondieron las preguntas.

007 crea seis tablas con RLS y permiso de lectura para `authenticated`, y una
vista `security_invoker` que respeta los permisos de las tablas. Los permisos
de escritura quedan reservados a la administración. El SDK tiene un límite
de espera de 15 segundos por petición. Si falla el guardado, se puede reintentar
desde resultados. Un reintento tras perder la respuesta puede mostrar como
récord anterior el valor que acababa de guardar el servidor.

### Comprobar el séptimo avance en Android

Este procedimiento histórico corresponde a la versión anterior a 008. Para
la versión actual, sigue la [prueba del octavo avance](#comprobar-el-octavo-avance-en-android).

1. Abre **Device Manager** en Android Studio y arranca el Pixel 10. En la
   configuración Flutter de `lib/main.dart`, agrega
   `--dart-define=SUPABASE_PUBLISHABLE_KEY=TU_CLAVE_PUBLICABLE` a **Additional run
   args**. En VS Code abre el proyecto en `D:\Flutter_Proyectos\retroquiz`,
   selecciona el Pixel 10 con **Flutter: Select Device** y usa el comando
   PowerShell de [ejecución](#ejecutar-desde-powershell) con `-d` si hace falta.
2. Abre la demo. Termina Volcánico, verifica el aviso de guardado omitido y
   comprueba que Arcoíris siga bloqueado. También prueba sin conexión.
3. Inicia sesión con tu cuenta existente. Comprueba el mismo récord volcánico
   y la misma imagen de perfil que antes de migrar. En **Storage > player-avatars**
   comprueba también el objeto de esa cuenta. Si tu récord anterior era menor
   a 700, Arcoíris aparece bloqueado.
4. Con una cuenta de prueba, termina Volcánico con 6 aciertos. El mapa debe
   mostrar 600 puntos y Arcoíris bloqueado. Repite con 8 y después con 5.
   El récord debe subir a 800 y conservarse ahí.
5. Entra en Arcoíris. Confirma el icono, las diez preguntas y la pantalla de
   resultados del mundo. Termina con 6 aciertos y revisa el total de 1400.
   Repite con 7 para llegar a 1500. Toca Glacial y verifica el aviso
   **Próximamente**. Los récords esperados son 800 y 700.
6. Cierra y abre la aplicación. Entra de nuevo y comprueba ambos récords.
   Inicia sesión con otra cuenta y comprueba que vea sus propios récords y
   su propio avatar. Prueba el desplazamiento hasta Núcleo del Universo.
7. Abandona una partida antes de la última pregunta. En otra, corta la red
   antes de guardar. Al reconectar, prueba **Reintentar guardado** y verifica
   que exista una sola fila por mundo. Repite la desconexión al abrir un
   cuestionario para probar **Reintentar carga**.
8. Verifica registro y confirmación de correo con una cuenta de prueba.
   Solicita recuperación y abre el enlace en el Android que lo solicitó.
   Cambia la contraseña y vuelve a iniciar sesión. Comprueba también el
   flujo de avatar privado del quinto avance.

Las pruebas unitarias cubren el banco, la mezcla y las reglas del mapa. Las de
widgets recorren ambas expediciones, la de 20 preguntas, el regreso al mapa y
los errores de carga y guardado. Los servicios usan un cliente Supabase con
HTTP simulado. Las migraciones se probaron en PostgreSQL aislado con roles y
datos ficticios. La validación de PostgREST, Auth, PKCE y Storage en el Supabase
del proyecto forma parte de la prueba manual de Android.

## Octavo avance de Planeta Glacial y Selva Cósmica

Estas instrucciones corresponden a la versión con la migración 008.

### Aplicar la migración 008

1. Abre el proyecto existente en el Dashboard de Supabase y ve a
   **SQL Editor > New query**. Usa el rol `postgres`. En **Authentication >
   Users**, copia los UUID de las cuentas de prueba y anota el avatar de cada
   una en **Storage > player-avatars**.
2. Sustituye el UUID de ejemplo en la primera consulta de abajo y ejecútala
   para cada cuenta. Ejecuta también los conteos de avatares y del banco.
   Guarda estos resultados para compararlos inmediatamente después de migrar.
3. En una consulta nueva pega completo el archivo
   [008_enable_glacial_and_cosmic.sql](supabase/migrations/008_enable_glacial_and_cosmic.sql),
   de `begin;` a `commit;`, y pulsa **Run**. En el proyecto del avance 7
   ya están aplicadas 004, 005, 006 y 007. En un proyecto nuevo el orden es
   **004 → 005 → 006 → 007 → 008**.
4. Vuelve a ejecutar las consultas de lectura. Compara récords, estados,
   total y cantidad de avatares con el paso 2. El banco conserva seis grupos
   de 30 preguntas, 180 IDs distintos y 180 preguntas en total. En la consulta
   de permisos se esperan `true, false, false, false, true, false` en ese orden.

008 reemplaza `complete_world(text, integer)` con la misma firma, retorno y
permisos. Solo marca Glacial y Selva como disponibles en las reglas de la RPC.
Conserva `auth.uid()`, el bloqueo por cuenta, la validación del mundo anterior y
del umbral y el guardado atómico con `greatest`. La tabla conserva sus
restricciones de puntuación y la RPC volcánica sigue usando la función general.

```sql
-- Repite por cuenta antes y después de 008, y al verificar cada resultado.
select world_id, best_score, completed,
       sum(best_score) over () as puntos_acumulados
from public.world_progress
where user_id = '00000000-0000-0000-0000-000000000000'::uuid
order by world_id;

select count(*) as avatares
from storage.objects
where bucket_id = 'player-avatars';

select category, count(*) as preguntas, min(id) as primero, max(id) as ultimo
from public.question_bank
group by category
order by min(id);

select count(*) as total, count(distinct id) as ids_distintos
from public.question_bank;

select
  has_table_privilege('authenticated', 'public.world_progress', 'SELECT') as leer,
  has_table_privilege('authenticated', 'public.world_progress', 'INSERT') as insertar,
  has_table_privilege('authenticated', 'public.world_progress', 'UPDATE') as editar,
  has_table_privilege('authenticated', 'public.world_progress', 'DELETE') as eliminar,
  has_function_privilege('authenticated', 'public.complete_world(text, integer)', 'EXECUTE') as guardar,
  has_function_privilege('anon', 'public.complete_world(text, integer)', 'EXECUTE') as guardar_anon;
```

### Comprobar el octavo avance en Android

1. Arranca el Pixel 10 en **Android Studio > Device Manager** y sigue
   [Ejecutar desde PowerShell](#ejecutar-desde-powershell). Si hay varios
   dispositivos, agrega `-d` seguido del identificador que muestra `flutter devices`.
2. Inicia sesión con la cuenta que conserva 700 en Volcánico y 800 en Arcoíris.
   Confirma el total de 1500, los dos mundos completados y el mismo avatar.
   Abre Planeta Glacial. Comprueba el icono de copo de nieve, la ambientación
   azul y diez preguntas. Selva Cósmica y Ciudad Neón empiezan bloqueadas.
3. Termina Glacial con 7 aciertos. Comprueba 700 puntos y **Progreso guardado.**
   Al volver al mapa confirma el récord de 700, el total de 2200 y el aviso
   de que faltan 100 puntos para Selva. En SQL comprueba la fila `glacial`.
   Repite con 8 aciertos. Debe mostrar 700 como récord anterior, guardar 800 y
   desbloquear Selva con un total de 2300.
4. Repite Glacial con 5 aciertos. Comprueba 500 como resultado del intento,
   800 como récord guardado y 2300 como total. Selva debe seguir disponible.
5. Abre Selva Cósmica. Comprueba el icono de bosque, la ambientación verde y
   diez preguntas. Termina con 9 aciertos y comprueba en el mapa y SQL el
   récord `cosmic` de 900 y el total de 3200. Si ya habías superado alguno
   de los récords del ejemplo, usa la suma de los mejores resultados reales.
6. Toca Ciudad Neón cuando aparezca **Desbloqueado · Próximamente**. Verifica
   que el aviso te deje en el mapa y que Núcleo del Universo siga bloqueado.
7. Cierra y abre la app. Entra al mapa y comprueba el avatar, los récords y
   el desbloqueo de Neón. Cierra sesión y entra con la cuenta que conserva
   900 en Volcánico. Verifica que vea sus propios récords, desbloqueos y avatar.
8. Desde bienvenida abre **Vista previa de mundos**, termina Volcánico y
   confirma **Demostración: el progreso no se guarda.** y que solo Volcánico
   permite jugar. Repite la consulta de récords para confirmar que la demo
   no añadió registros ni cambió puntos.

## Noveno avance de Ciudad Neón y Núcleo del Universo

Ciudad Neón tiene diez preguntas y Núcleo del Universo tiene veinte. Cada
partida selecciona preguntas distintas y equilibradas entre las seis categorías,
mezcla las opciones y conserva las respuestas correctas. Las respuestas se
califican en Flutter. El servidor valida sesión, progresión, rangos y permisos.

Al guardar una partida completa de Núcleo, el resultado ofrece **Ver victoria**.
La pantalla muestra los puntos de ese intento y el total de mejores récords
consultado para la misma cuenta. Incluso una partida de cero aciertos concede
Polímata si finaliza y se guarda. El mapa consulta `world_progress` al abrirse
y al volver de una partida. Muestra **Polímata** si la fila `core` de la cuenta
tiene `completed = true`, incluso después de reiniciar la app y volver a iniciar
sesión. El botón **Volver al mapa** deja disponibles las partidas ya abiertas.

Si falla el guardado, el resultado conserva los puntos del intento mientras
permanece abierto y ofrece **Reintentar guardado**. Si el guardado se confirmó
y falla la consulta del total, **Reintentar carga de victoria** vuelve a consultar
el progreso. Una respuesta perdida del servidor puede reintentarse sin sumar
puntos dos veces, porque el guardado conserva el máximo por cuenta y mundo.

### Aplicar la migración 009

1. En el Dashboard de Supabase, abre **SQL Editor > New query** con el rol
   `postgres`. Copia desde **Authentication > Users** los UUID de tus cuentas
   de prueba. Ejecuta las consultas de lectura de esta sección y guarda los
   resultados para compararlos después.
2. Si la base ya tiene las migraciones 004 a 008, pega y ejecuta completo solo
   [009_enable_neon_and_core.sql](supabase/migrations/009_enable_neon_and_core.sql).
   En una base nueva, el orden es **004 → 005 → 006 → 007 → 008 → 009**.
3. Repite las consultas. Confirma que los récords y los avatares coincidan con
   el registro previo, que el banco conserve 180 IDs únicos y seis categorías
   de 30 preguntas, y que aparezcan las dos reglas habilitadas en la RPC.

009 reemplaza `complete_world(text, integer)` con la misma firma y permisos.
Habilita los dos últimos mundos y conserva el bloqueo transaccional por cuenta,
el `ON CONFLICT` con `greatest`, RLS y la compatibilidad con la RPC volcánica.
Las restricciones de puntuación siguen en `world_progress`, según 006.

```sql
-- Sustituye el UUID para consultar cada cuenta antes y después de migrar.
select world_id, best_score, completed
from public.world_progress
where user_id = '00000000-0000-0000-0000-000000000000'::uuid
order by array_position(array['volcanic','rainbow','glacial','cosmic','neon','core'], world_id);

select coalesce(sum(best_score), 0) as puntos_acumulados,
       count(*) filter (where completed) as mundos_completados,
       coalesce(bool_or(world_id = 'core' and completed), false) as polimata
from public.world_progress
where user_id = '00000000-0000-0000-0000-000000000000'::uuid;

select count(*) as avatares from storage.objects where bucket_id = 'player-avatars';

select category, count(*) as preguntas, min(id) as primero, max(id) as ultimo
from public.question_bank
group by category
order by min(id);

select count(*) as preguntas, count(distinct id) as ids_unicos
from public.question_bank;

-- Debe mostrar ('neon', 'cosmic', 3200, true) y ('core', 'neon', 4200, true).
select pg_get_functiondef('public.complete_world(text, integer)'::regprocedure);
```

### Comprobar el noveno avance en Android

1. En Android Studio, inicia el Pixel 10 desde **Device Manager**. Ejecuta
   RetroQuiz siguiendo [Ejecutar desde PowerShell](#ejecutar-desde-powershell)
   o la configuración de Android Studio. Inicia sesión con tu cuenta de
   pruebas y compara el total y los récords del mapa con las consultas SQL.
2. Completa Selva Cósmica y, si tu total real es inferior a 3200, mejora tus
   récords hasta alcanzar el umbral. Abre Ciudad Neón. Comprueba el icono de
   ciudad, la paleta neón y el contador de diez preguntas. Completa la partida,
   revisa aciertos, errores y récords, espera **Progreso guardado.** y confirma
   la fila `neon` al regresar al mapa.
3. Comprueba que Núcleo requiera Neón completado y 4200 puntos. Si faltan
   puntos, mejora tus récords. Abre Núcleo y verifica **Pregunta 1 de 20**,
   **Pregunta 10 de 20** y **Pregunta 20 de 20**. En la décima se debe poder
   **Avanzar** y en la vigésima debe aparecer **Ver resultado**.
4. Comprueba los resultados de Núcleo. Cada acierto vale 100 puntos y el
   máximo del intento es 2000. Tras **Progreso guardado.**, pulsa
   **Ver victoria**. Revisa la felicitación, **Polímata**, el puntaje del
   intento y el total real. Pulsa **Volver al mapa** para comprobar los seis
   mundos completados, los récords, el total y el reconocimiento.
5. Cierra la app sin cerrar sesión, ábrela y pulsa **Comenzar aventura**.
   Comprueba el reconocimiento y los récords. Repite Núcleo con menos
   aciertos y verifica que su récord, el total y Polímata se conserven.
   Pulsa **Cerrar sesión** en el mapa, entra con otra cuenta que solo haya
   completado Volcánico y comprueba su
   progreso propio. Desde bienvenida prueba **Vista previa de mundos**.
   Solo Volcánico abre una partida y la demo no consulta ni guarda progreso.
6. Para comprobar el reintento en un primer intento de Núcleo, desconecta
   la red al terminar la partida, espera el error y revisa que se conserven
   los resultados y aún no aparezca **Ver victoria**. Reconecta y pulsa
   **Reintentar guardado**. Comprueba la victoria y una sola fila `core`.
   Para probar la segunda consulta por separado, corta la red tras guardar,
   pulsa **Ver victoria**, reconecta y usa **Reintentar carga de victoria**.
7. Desde la raíz del repositorio, ejecuta las verificaciones finales.

```powershell
flutter analyze
flutter test
dart run tool/generate_question_migration.dart --check
git diff --check
git status
git diff --stat
```

## Configurar Supabase

1. Usa el proyecto `https://gnpsqairefmqaudvkovv.supabase.co`.
2. Verifica que el proveedor de correo permita registro y contraseña. Mantén la
   política: mínimo ocho caracteres, una mayúscula, una minúscula, un número y un
   símbolo. La aplicación también la valida.
3. Obtén la **Publishable key** en la configuración de claves API del proyecto.
   Debe comenzar con `sb_publishable_`. Pásala al ejecutar o compilar.
4. Con **Confirm email** activado, revisa la configuración del envío de correo y
   la **Site URL** usada por el enlace de confirmación. Confirma en el navegador
   y regresa a la app para iniciar sesión manualmente. El enlace de recuperación
   de contraseña se configura por separado como se indica en el sexto avance.
5. Si estás preparando un proyecto vacío, aplica una sola vez la
   [migración de progreso](supabase/migrations/004_world_progress.sql).
6. Si la migración de avatares está pendiente, revisa la
   [migración de avatares](supabase/migrations/005_player_avatars.sql) y ejecútala
   completa una vez en **SQL Editor > New query**.
7. En **Storage**, comprueba que `player-avatars` sea privado, que tenga un límite
   de 2 MB por archivo y que permita `image/jpeg` y `image/png`.
8. Aplica las migraciones pendientes en orden. Si aún faltan 006 y 007,
   sigue [los pasos del séptimo avance](#aplicar-las-migraciones-del-séptimo-avance).
   A continuación aplica [008](#aplicar-la-migración-008) y
   [009](#aplicar-la-migración-009), según corresponda.

No pongas claves reales en código, README, pruebas o archivos versionados. Nunca
uses una clave secreta `sb_secret_`, una clave `service_role` ni la contraseña de
PostgreSQL en Flutter. La app rechaza valores sin prefijo de Publishable key.
Las claves públicas de una app cliente no sustituyen las políticas del backend.

Sin clave aparece un aviso de configuración en bienvenida y login. Los botones
de autenticación quedan deshabilitados y la demo sigue disponible. Si falla la
inicialización se muestra un mensaje sin detalles ni claves.

### Confirmación que termina en localhost

`SupabaseAuthService.signUp` no establece `emailRedirectTo`; Supabase usa la
**Site URL**. Revisa manualmente **Authentication > URL Configuration**:

- Si **Site URL** apunta a localhost, cámbiala por una página HTTPS propia ya
  desplegada que indique regresar a la app. En un iPhone, localhost es el teléfono.
- Revisa **Redirect URLs**, la lista de destinos permitidos. Agregar una dirección
  aquí no cambia por sí solo el destino predeterminado.
- Como alternativa futura, configura primero un deep link en Android/iOS y en
  Supabase; después podrá pasarse como `emailRedirectTo`. Este avance no lo añade.
- Para una demo privada puedes desactivar temporalmente **Confirm email**; las
  cuentas nuevas podrán entrar sin verificar el correo. No prueba la confirmación.

No se cambia configuración remota ni se inventa un destino. Tras corregirla,
prueba con un correo nuevo y revisa la confirmación en **Authentication > Users**.
Si personalizaste la plantilla del correo, comprueba también su enlace.
Consulta la [documentación de redirecciones](https://supabase.com/docs/guides/auth/redirect-urls).

## Ejecutar desde PowerShell

Para Android, instala Flutter 3.47.0 o superior compatible con Dart `^3.13.2`,
Android Studio con su SDK, y prepara un emulador o dispositivo. Comprueba el
entorno con `flutter doctor`. La aventura autenticada requiere conexión y la
Publishable key del proyecto. La vista previa funciona sin credenciales.

```powershell
Set-Location 'D:\Flutter_Proyectos\retroquiz'
flutter pub get
flutter devices
# Pega la Publishable key al solicitarla; no la escribas en archivos del repo.
$retroquizPublishableKey = Read-Host 'Publishable key de Supabase'
flutter run --dart-define="SUPABASE_PUBLISHABLE_KEY=$retroquizPublishableKey"
```

Con varios dispositivos, agrega `-d ID_DEL_DISPOSITIVO`. También puedes usar
`-d chrome` con Chrome instalado. Para compilar un APK:

```powershell
flutter build apk --dart-define="SUPABASE_PUBLISHABLE_KEY=$retroquizPublishableKey"
Remove-Variable retroquizPublishableKey
```

`--dart-define` es un valor de compilación: si cambias la clave, detén y ejecuta
la app de nuevo; un hot reload no lo actualiza. Android incluye permiso de
Internet y macOS permiso de conexiones salientes.

Para el Pixel 10 y los comandos de compilación debug y release consulta la
[guía final](docs/validacion-final.md#preparar-el-pixel-10-y-el-apk). La
configuración actual de release usa la firma de depuración.

## Ejecutar desde Android Studio

1. Abre esta carpeta como proyecto Flutter y descarga las dependencias.
2. Selecciona un emulador o dispositivo.
3. En **Run > Edit Configurations**, abre la configuración Flutter para
   `lib/main.dart`. En **Additional run args** agrega
   `--dart-define=SUPABASE_PUBLISHABLE_KEY=TU_PUBLISHABLE_KEY`, reemplazando el
   marcador por tu Publishable key.
4. Mantén esa configuración local, sin compartirla como archivo del proyecto ni
   versionarla. Ejecuta la app. También puedes usar la terminal integrada con los
   comandos de PowerShell anteriores.

## Comprobación manual

1. Entra a **Comenzar aventura > Crear una cuenta**. Prueba correo inválido,
   contraseña que incumpla cada regla y confirmación diferente: no deben enviarse.
   Comprueba que los dos ojos muestran y ocultan cada campo por separado.
2. Registra un correo accesible con una contraseña válida. Durante la espera
   aparece un indicador y se evitan solicitudes repetidas.
3. Con confirmación activada, debes ver **¡Revisa tu correo!** en una pantalla
   independiente. Pulsa **Ir a iniciar sesión** o Atrás: ambos vuelven al login,
   sin dejar el registro debajo. Confirma el enlace del correo antes de entrar.
   Revisa el usuario y su confirmación en **Authentication > Users** de Supabase.
   Supabase puede dar una respuesta ambigua si el correo ya existe.
4. Intenta entrar antes de confirmar: se muestra el aviso correspondiente.
   Prueba una contraseña incorrecta: no debe abrir el mapa.
5. Con los datos correctos debe abrir **Mapa de mundos** sin el aviso de demo.
   Si desactivaste Confirm email, el registro puede devolver una sesión y abrir
   el mapa directamente.
6. Reinicia y abre **Vista previa de mundos**: debe verse el aviso de demo.
   Juega el Volcánico, revisa resultados y vuelve al mapa. No se guarda progreso
   ni se llama al servicio de autenticación desde la demo.
7. Sin conexión, el formulario debe mostrar un mensaje y permitir reintentar.

### Comprobar la reutilización de sesión en Android

Supabase ya restauraba la sesión desde su almacenamiento local. La bienvenida
siempre abría el login porque **Comenzar aventura** no consultaba `currentSession`.
Ahora la app conserva la bienvenida al iniciar y consulta la sesión al pulsar
ese botón. Si el token está vencido, espera hasta 15 segundos a que el SDK lo
renueve. Si al terminar la comprobación sigue sin una sesión vigente, abre el
login. **Cerrar sesión** usa el cierre local del SDK para este dispositivo.

1. En el Pixel 10, ejecuta la app con la configuración Flutter habitual. Entra
   con tu cuenta principal y comprueba el avatar, la puntuación y Polímata.
2. Detén la ejecución sin pulsar **Cerrar sesión**. Vuelve a ejecutar con la
   misma instalación y configuración, sin borrar los datos de la app. Debe
   aparecer la bienvenida. Pulsa **Comenzar aventura** y comprueba que abra
   directamente el mapa con la misma cuenta.
3. Pulsa **Cerrar sesión** en la barra del mapa. Debe regresar a la bienvenida.
   Detén la ejecución, vuelve a iniciar y pulsa **Comenzar aventura**. Debe abrir
   el login. Entra con la cuenta secundaria y verifica su avatar y progreso.
4. Con una sesión iniciada, vuelve a la bienvenida con Atrás y pulsa
   **Vista previa de mundos**. Comprueba el aviso de demostración. Regresa a la
   bienvenida y pulsa **Comenzar aventura** para confirmar que la sesión sigue activa.
5. Para probar una renovación fallida, deja la app detenida, con una sesión
   guardada, hasta superar la duración configurada del token de acceso. Activa
   el modo avión antes de volver a abrirla. Pulsa **Comenzar aventura** y
   comprueba que abre el login cuando la sesión no se puede renovar. Restaura
   la conexión para volver a entrar en la cuenta.

## Pruebas

No requieren Publishable key, credenciales reales ni acceso al proyecto Supabase:

```powershell
flutter analyze
flutter test
git diff --check
```

Se comprueban validaciones, errores, carga, solicitudes duplicadas, navegación
con y sin sesión, confirmación de correo, demostración y respuestas tardías al
abandonar el login. Las pruebas de interfaz usan un servicio simulado; el envío
de correo y la autenticación contra Supabase se comprueban manualmente.
Se conservan las pruebas del banco local, las respuestas aleatorias y las
partidas con 0, 6 y 10 aciertos, resultados y reinicio.
También se comprueban los ojos independientes, el registro con error y el
desplazamiento del mapa en pantallas pequeñas con plataformas Android/iOS.
Las pruebas de avatar verifican la ruta por cuenta, la descarga autenticada, el
reemplazo del objeto, la validación local, los avisos de error y la demo con una
sesión previa. Usan dobles de prueba y respuestas HTTP simuladas.
Las de repaso cubren acceso por cuenta, 10 y 20 preguntas, preferencia por
preguntas nuevas, agotamiento, abandono, reintento, repetición y ausencia de
escrituras de progreso. La guía final incluye la matriz de pruebas por requisito.

## Límites y recursos

La base conserva una fila por jugador y mundo con el mejor récord y la marca
de finalización. Los aciertos y errores de un intento se muestran al terminar
y se pierden al salir de sus resultados. Flutter calcula la puntuación y la
RPC comprueba la sesión, los límites y los desbloqueos. El catálogo oficial y
su procedencia se describen en [Banco oficial](#banco-oficial).

El mapa usa colores y componentes del proyecto e iconos de Material. El robot
de login se reproduce con Rive desde `assets/animations/robot-login.riv`. El
repositorio carece de una atribución o licencia específica verificable para
ese archivo, por lo que su procedencia queda pendiente de documentar.

El mapa conserva un único `ListView`: respecto al commit `cc5b4fa`, el tercer
avance solo agregó el aviso de demo y un espacio de 16 píxeles. No se modifican
sus físicas de desplazamiento sin un defecto reproducible. Al probarlo en el
emulador, revisa ambos extremos de la lista y el comportamiento al soltar el dedo.

Referencias oficiales: [inicialización de Flutter](https://supabase.com/docs/reference/dart/initializing),
[inicio de sesión](https://supabase.com/docs/reference/dart/auth-signinwithpassword) y
[registro y confirmación de correo](https://supabase.com/docs/reference/dart/auth-signup).

## Cuarto avance: cómo funciona el progreso

Esta sección describe el comportamiento histórico de la migración 004.
Para la versión actual, usa las [reglas de progresión](#mundos-y-progresión)
y las [pruebas del octavo avance](#comprobar-el-octavo-avance-en-android).

La tabla nueva `world_progress` contiene `user_id`, `world_id` (`volcanic`),
`best_score` (0–1000, múltiplos de 100) y `completed`. La clave primaria combina
usuario y mundo: repetir una partida no crea otra fila. No requiere tablas de
mundos, perfiles ni preguntas remotas.

La función SQL `complete_volcanic_world(p_score)` obtiene el usuario con
`auth.uid()`, inserta su progreso y, si ya existe, usa `greatest` para conservar
el máximo. Todo ocurre en una operación, incluso si llegan dos guardados a la vez.
La política RLS permite a cada cuenta leer solamente sus filas; los visitantes
no tienen permisos. `authenticated` solo tiene `SELECT` en la tabla: no puede
insertar, actualizar ni borrar directamente. El guardado pasa por la RPC, que usa
`security definer`, `search_path = ''` y nombres de tabla con esquema explícito.
Ejecuta la migración como `postgres` en SQL Editor, que será el propietario.
La función comprueba que `auth.uid()` no sea nulo y que los puntos no sean nulos,
estén entre 0 y 1000 y sean múltiplos de 100. Solo `authenticated` recibe `EXECUTE`.
El cliente envía únicamente `p_score`; el usuario se obtiene de la sesión del
servidor y no se acepta como parámetro. La RPC devuelve solo la fila que acaba
de guardar para ese usuario, aunque su propietario pueda saltarse RLS.

Las preguntas y el cálculo de puntos siguen siendo locales. El servidor no
comprueba las respuestas ni que se hayan completado las 10 preguntas: una cuenta
autenticada puede enviar cualquier puntuación válida, incluido 1000. Estas
validaciones protegen el acceso y el formato de los datos; no evitan trampas.

Funciones nuevas y cambios que puedes explicar en clase:

| Función o propiedad | Explicación |
| --- | --- |
| `WorldProgress.fromJson` | Convierte la fila recibida en un objeto con cuatro datos. |
| `currentUserId` | Obtiene el identificador de la cuenta que tiene sesión. |
| `loadVolcanicProgress` | Consulta solo el Volcánico del usuario actual; devuelve `null` si todavía no hay partida. |
| `saveVolcanicProgress` | Comprueba la cuenta y los puntos, llama a la función SQL y devuelve la fila guardada. |
| Métodos de `UnavailableProgressService` | Devuelven un error controlado cuando Supabase no está configurado. |
| `_loadProgress` | Muestra carga, consulta el servicio y actualiza el mapa con `setState`; permite reintentar si falla. |
| `_secondWorldUnlocked` | Comprueba que sea una partida real y que el Volcánico esté completado. |
| `_openVolcanicWorld` | Abre la partida con `Navigator` y recarga el progreso al regresar de los resultados. |
| `_showSecondWorld` | Muestra que Reino Arcoíris ya está desbloqueado y tendrá preguntas después. |
| `_saveProgress` | Guarda al abrir resultados, evita solicitudes duplicadas y muestra éxito o un botón para reintentar. |
| `complete_volcanic_world` (SQL) | Inserta o actualiza una sola fila, manteniendo la mejor puntuación. |

`initState` inicia la consulta del mapa o el guardado de resultados una vez.
En la partida captura la cuenta inicial; si cambia o desaparece la sesión, el
servicio rechaza el guardado. `_nextQuestion` ahora espera a que cierres resultados
antes de cerrar también la partida: así vuelves al mapa y consultas el dato guardado.
`main`, bienvenida y login pasan el mismo servicio con parámetros normales de
constructores, sin gestores de estado adicionales ni dependencias nuevas de producción.

La demo omite tanto consultas como guardados, incluso si Supabase conserva una
sesión anterior. Si falla el guardado, los resultados permanecen visibles y puedes
reintentar antes de salir. No hay cola local de partidas pendientes; si sales, ese
resultado no se conserva para reintentar después. Si se perdió la respuesta pero el
servidor sí guardó, repetir la petición mantiene una única fila y el máximo.
Las peticiones de progreso tienen un límite de espera de 15 segundos.

## Comprobar el cuarto avance en Android Studio

1. Verifica en **Table Editor** que exista `world_progress` y que tenga RLS activado.
2. Usa la configuración Flutter de Android Studio descrita arriba, con tu
   Publishable key local. Ejecuta en un emulador o teléfono con Internet.
3. Inicia sesión con una cuenta sin progreso. Reino Arcoíris debe estar bloqueado.
   Abandona una partida antes de la décima pregunta: no debe aparecer una fila.
4. Termina las 10 preguntas. En resultados debe aparecer **Progreso guardado**.
   Comprueba en Supabase una fila con el UUID de esa cuenta, `world_id = volcanic`,
   los puntos obtenidos y `completed = true`.
5. Pulsa **Volver al mapa**. Debe mostrar **Completado**, la mejor puntuación y
   Reino Arcoíris desbloqueado. Al tocar el segundo mundo aparece el aviso; todavía
   no abre otro cuestionario.
6. Repite con menos aciertos: debe quedar una sola fila y conservar el récord.
   Repite con más aciertos y comprueba que aumente.
7. Detén y vuelve a ejecutar la app; entra nuevamente por login. El mapa debe
   recuperar el récord y el desbloqueo. El SDK conserva la sesión, pero la entrada
   sigue siendo explícita por login, como en el tercer avance.
8. Regresa a bienvenida e inicia sesión con otra cuenta: debe ver su propio mapa,
   sin el progreso de la anterior. Revisa las políticas RLS en Supabase;
   **Table Editor** con permisos de administrador puede mostrar ambas cuentas.
9. Abre **Vista previa de mundos**, termina una partida y vuelve al mapa: muestra
   el aviso de demo, no desbloquea el segundo mundo ni modifica filas, aunque haya
   una sesión anterior.
10. Entra al mapa con conexión y después desconecta Internet antes de terminar.
    Espera el error, recupera Internet y pulsa **Reintentar guardado**. Debe guardar
    sin duplicar filas. También entra sin red al mapa, cuando sea posible, y usa
    **Reintentar carga** después de reconectar.

Las nuevas pruebas de interfaz recorren partidas completas, abandono, demo con
sesión previa, errores/reintento, recuperación y desbloqueo. Las pruebas del
servicio usan el cliente Supabase real con respuestas HTTP simuladas (`http` se
añadió solo a `dev_dependencies`). Verifican llamadas, filtros, datos y errores.
El comportamiento SQL del máximo se simula en estas pruebas: ejecutar la migración,
comprobar la concurrencia y verificar RLS contra Supabase real siguen siendo pasos
manuales; las pruebas no usan credenciales ni cambian el backend.

Referencias del guardado: [llamadas RPC desde Flutter](https://supabase.com/docs/reference/dart/rpc)
y [políticas RLS](https://supabase.com/docs/guides/database/postgres/row-level-security).

## Quinto avance de avatar privado

El icono de perfil de **Mapa de mundos** abre el selector de imágenes. Flutter
comprueba el tamaño, identifica el formato por los bytes y verifica que la imagen
se pueda abrir. El bucket privado aplica también el límite de bytes y la lista de
tipos MIME admitidos.

El servicio usa el ID de la sesión para leer y guardar `<uid>/avatar`. El archivo
se reemplaza en la misma ruta aunque cambie de JPG a PNG. Al abrir el mapa,
consulta si hay avatar y descarga sus bytes con el token de la sesión. Una cuenta
sin imagen ve el icono de perfil. Las políticas de Storage permiten leer,
insertar y reemplazar únicamente el objeto cuyo nombre coincide con
`auth.uid() || '/avatar'`. Una política restrictiva aplica ese aislamiento aunque
ya existan permisos generales de Storage. La demo omite toda interacción con el
servicio.
[Control de acceso de Supabase Storage](https://supabase.com/docs/guides/storage/security/access-control).

### Probar el avatar en Android Studio

1. Aplica la migración de avatares y usa la configuración Flutter descrita arriba.
   Detén por completo la app y pulsa **Run** para cargar el plugin nuevo.
2. Guarda un JPG y un PNG pequeños en el dispositivo. En el emulador puedes
   arrastrarlos a su ventana para copiarlos a **Descargas**.
3. Inicia sesión con la cuenta A. Toca el icono de perfil arriba a la derecha,
   identificado como **Cambiar avatar**, y elige una imagen. Debe aparecer
   **Avatar guardado** y verse la imagen en el mapa. En Storage debe haber un
   objeto en la carpeta del UUID de A.
4. Cambia al otro formato. Comprueba que se actualice la imagen y se conserve un
   solo objeto. Detén la app, vuelve a ejecutarla e inicia sesión con A para
   comprobar que recupera el avatar.
5. Vuelve a la bienvenida e inicia sesión con B. Comprueba que vea su propio
   avatar o el icono de perfil. Guarda una imagen con B y revisa que la de A
   siga igual. Abre **Vista previa de mundos** con una sesión previa y verifica
   que no aparezca el control de avatar.
6. Cancela el selector y comprueba que se conserve el avatar. Prueba una imagen
   de más de 2 MB y un formato no admitido, como WebP si el selector lo muestra.
   Desactiva la red después de abrir el mapa para probar el aviso de subida.
   Para probar la recuperación, entra al mapa y corta la red antes de que
   termine la consulta. Reconecta y pulsa **Reintentar** si aparece el aviso.
7. Completa el Volcánico y comprueba que se guarde el progreso, se muestre el
   récord y se desbloquee Reino Arcoíris.

Si Android cierra RetroQuiz mientras está abierto el selector, vuelve a iniciar
sesión y selecciona la imagen de nuevo.

Para verificar las políticas en Supabase real, usa un cliente HTTP con la
Publishable key en `apikey` y el token de acceso de B en `Authorization: Bearer`.
Prueba GET contra `/storage/v1/object/authenticated/player-avatars/<uid-de-A>/avatar`
y POST con una imagen válida y `x-upsert: true` contra
`/storage/v1/object/player-avatars/<uid-de-A>/avatar`. Ninguna operación debe
tener éxito. Repite con el UUID propio para verificar el acceso autorizado y
prueba abrir la URL pública del objeto sin sesión. El panel de Storage tiene
permisos de administrador y sirve para inspeccionar los objetos. Las pruebas
automáticas no ejecutan estas comprobaciones contra el proyecto remoto.

## Avance 6 · Recuperación de contraseña en Android

En **Iniciar sesión**, pulsa **¿Olvidaste tu contraseña?**. Si ya escribiste
tu correo, el formulario lo reutiliza. Supabase envía el enlace cuando
corresponde y la aplicación muestra el mismo mensaje de confirmación sin
indicar si la dirección tiene una cuenta. Los límites de envío los aplica
Supabase. Cada formulario impide el doble envío mientras espera la respuesta.

### Configuración de Supabase

1. Abre **Authentication > URL Configuration** en el proyecto Supabase.
   Agrega exactamente `com.retroquiz.aventuramultiverso://auth/recuperar`
   en **Redirect URLs** y guarda. Usa la entrada exacta, sin comodines.
   El **Site URL** existente sigue siendo el destino predeterminado del registro.
2. En **Authentication > Email Templates > Reset Password**, comprueba que
   el botón del mensaje apunte a `{{ .ConfirmationURL }}`. La plantilla
   predeterminada ya lo incluye. Esa URL permite que Supabase verifique el
   enlace antes de redirigir a Android.
3. Si usas el SMTP predeterminado, prueba con una cuenta confirmada cuyo
   correo pertenezca al equipo del proyecto. Para entregar a otros usuarios,
   configura un proveedor en **Authentication > SMTP Settings**. Si el
   proveedor reescribe enlaces mediante seguimiento de clics, desactívalo
   para los correos de autenticación.

[Redirecciones de Supabase](https://supabase.com/docs/guides/auth/redirect-urls)
· [Plantillas de correo](https://supabase.com/docs/guides/auth/auth-email-templates)
· [SMTP de Supabase](https://supabase.com/docs/guides/auth/auth-smtp)

### Ejecutar y comprobar en Android

- **Android Studio.** Abre `D:\Flutter_Proyectos\retroquiz` como proyecto
  Flutter, ejecuta `flutter pub get` y selecciona un emulador Android o un
  dispositivo físico. En **Run > Edit Configurations**, selecciona la
  configuración Flutter de `lib/main.dart`. Agrega
  `--dart-define=SUPABASE_PUBLISHABLE_KEY=TU_PUBLISHABLE_KEY` a **Additional
  run args**, sustituye el marcador y ejecuta con **Run**.
- **VS Code.** Abre la misma carpeta, inicia el emulador y ejecuta estos
  comandos desde la terminal integrada de PowerShell. Usa el identificador
  Android que muestre `flutter devices`.

```powershell
Set-Location 'D:\Flutter_Proyectos\retroquiz'
flutter pub get
flutter devices
$retroquizAndroidId = Read-Host 'ID del dispositivo Android'
$retroquizPublishableKey = Read-Host 'Publishable key de Supabase'
flutter run -d $retroquizAndroidId "--dart-define=SUPABASE_PUBLISHABLE_KEY=$retroquizPublishableKey"
```

Si ya tenías la app abierta, detén la ejecución y vuelve a compilar para
instalar el cambio del manifiesto de Android.

1. Con una cuenta de prueba confirmada, entra a **Iniciar sesión** y pulsa
   **¿Olvidaste tu contraseña?**. Prueba un correo vacío y uno mal escrito,
   luego envía el correo de la cuenta y comprueba la confirmación.
2. Abre el correo en el navegador o cliente de correo del **mismo emulador o
   teléfono** que solicitó el enlace. Mantén RetroQuiz en segundo plano y
   pulsa el enlace. Android debe abrir la pantalla **Nueva contraseña**.
3. Prueba una contraseña débil y una confirmación distinta. Escribe una nueva
   contraseña válida, confirma y pulsa **Actualizar contraseña**. Comprueba
   el aviso de éxito y el regreso a **Iniciar sesión**. Prueba que la
   contraseña anterior se rechaza y que la nueva abre el mapa.
4. Vuelve a abrir el enlace usado. Si el navegador devuelve el error a
   RetroQuiz, debe aparecer un aviso para solicitar otro. Solicita un enlace
   nuevo respetando los límites de Supabase, cierra la app sin borrar sus
   datos y abre el nuevo correo para comprobar el arranque desde el enlace.
5. Para probar la falta de conexión, corta la red antes de enviar el correo
   o de actualizar la contraseña, comprueba el aviso y vuelve a intentarlo
   al reconectar. Si falla el canje después de que Android abre RetroQuiz,
   usa **Reintentar** en el aviso. Si el enlace ya venció o el navegador
   consumió el enlace antes de abrir la app, solicita uno nuevo.

### Seguridad y alcance

Android entrega la URL a `app_links` cuando RetroQuiz ya está abierto y
cuando el enlace inicia la aplicación. Flutter acepta el código PKCE en la
ruta configurada y lo canjea con el verificador guardado en la instalación
que pidió el enlace. Abrir el correo desde otro equipo o borrar los datos de
la app impide completar ese canje.

El cliente de recuperación mantiene su sesión temporal en memoria, fuera del
cliente que usa el mapa. Se requiere el tipo de evento `passwordRecovery` y
una sesión vigente para llamar a `updateUser`. Al terminar o cancelar, la
aplicación borra la sesión local y solicita su revocación en Supabase. El
formulario se habilita en Android con `SUPABASE_PUBLISHABLE_KEY`. Las pruebas
automatizadas simulan la autenticación y la llegada de enlaces. La entrega
del correo, la apertura desde Android y el nuevo inicio de sesión requieren
la comprobación manual descrita arriba.
