# Auditoría y validación final de RetroQuiz

El documento actualizado de requerimientos del 14 de noviembre de 2026 define
los estados de esta matriz. Para el banco se consultó la portada y la estructura
del PDF oficial de 27 páginas y se contrastó su distribución con el código.
Historia tiene 31 entradas numeradas en el PDF. El banco incorpora 30 según
la decisión del avance 7. El repositorio conserva el cotejo previo y las demás
excepciones en [Banco oficial](../README.md#banco-oficial). Las instrucciones
originales de Microsoft Teams no estuvieron disponibles durante esta revisión.

## Matriz de trazabilidad

La evidencia automatizada se ejecuta con datos de prueba. Las operaciones con
las dos cuentas reales forman parte de la validación manual de esta versión.

| ID | Estado | Archivos y evidencia de implementación | Pruebas y validación manual |
| --- | --- | --- | --- |
| RF-01 | Cumplido | `auth_service.dart`, `welcome_screen.dart`, `login_screen.dart`, `register_screen.dart`. Supabase Auth, confirmación, sesión retenida y cierre explícito. | `auth_screen_test.dart`, `auth_session_test.dart`, `password_recovery_*_test.dart`. Sesión reutilizada en Android durante el avance 9. Renovación fallida cubierta en pruebas. Etapas 1, 4 y 5 pendientes en esta versión. |
| RF-02 | Cumplido | `welcome_screen.dart`, `world_map_screen.dart`, `world.dart`. Mapa con seis mundos, mejores récords, total y mensajes de progreso. | `widget_test.dart`, `world_map_scroll_test.dart`, `progress_screen_test.dart`, `review_mode_test.dart`. Etapas 1, 4 y 5. |
| RF-03 | Cumplido | `world_progress.dart`, `world_map_screen.dart`, `009_enable_neon_and_core.sql`. Umbral y finalización previa en cliente y RPC. | `world_progress_test.dart`, `progress_screen_test.dart`, `review_mode_test.dart`. Revisar Arcoíris y Glacial con la secundaria en la etapa 5. |
| RF-04 | Cumplido | `official_questions.dart`, `questions_data.dart`, `question_service.dart`, `007_question_bank.sql`. 180 IDs únicos, seis categorías, mezcla de preguntas y opciones. | `questions_data_test.dart`, `question_service_test.dart`, `review_selection_test.dart`, generador `--check`. Comprobar muestra y conteos en etapas 2 a 4 y 7. |
| RF-05 | Cumplido | `question.dart`, `quiz_screen.dart`. Cuatro opciones y validación del índice barajado. | `quiz_screen_test.dart`, `questions_data_test.dart`, `review_mode_test.dart`. Etapa 2. |
| RF-06 | Cumplido | `quiz_screen.dart`. Retroalimentación inmediata y respuesta correcta si hubo error. | `quiz_screen_test.dart`, `review_mode_test.dart`. Etapa 2. |
| RF-07 | Cumplido | `quiz_screen.dart`. El primer toque bloquea opciones, habilita **Avanzar** y la última pregunta abre resultados una sola vez. | `quiz_screen_test.dart`, `progress_screen_test.dart`, `review_mode_test.dart`. Etapas 2 y 3. |
| RF-08 | Cumplido | `world.dart`, `quiz_result_screen.dart`, `progress_service.dart`, `009_enable_neon_and_core.sql`. 100 por acierto, 0 por error, total por máximos y RPC con `greatest`. | `quiz_screen_test.dart`, `progress_service_test.dart`, `progress_screen_test.dart`. Los récords reales se cotejan en las etapas 1, 5 y 7. En las cuentas de entrega basta abrir **Mejorar récord** y salir antes del resultado. |
| RF-09 | Parcialmente cumplido | `auth_service.dart`, `avatar_service.dart`, `progress_service.dart`, migraciones `004` a `009`. La cuenta, el avatar, el mejor resultado y `completed` persisten. El detalle de cada intento se limita a su pantalla de resultados. | `auth_session_test.dart`, `avatar_test.dart`, `progress_service_test.dart` y `progress_screen_test.dart`. Cotejo de las dos cuentas en etapas 1, 4, 5 y 7. |
| RF-10 | Cumplido | `avatar_service.dart`, `player_avatar_button.dart`, `005_player_avatars.sql`. JPG o PNG de hasta 2 MB y bucket privado con ruta por UUID. | `avatar_test.dart` comprueba validación y operaciones HTTP simuladas. Revisar avatar existente en etapas 1 y 5. La prueba de reemplazo descrita en el README se reserva para una cuenta de prueba. |
| RF-11 | Cumplido | `quiz_result_screen.dart`, `victory_screen.dart`, `world_progress.dart`, `world_map_screen.dart`. Guardar Núcleo habilita la victoria y su finalización da Polímata. | `progress_screen_test.dart`, `world_progress_test.dart`, `review_mode_test.dart`. Polímata reportado en el avance 9. Etapas 1 y 3 verifican que se conserve. |
| RF-12 | Cumplido | `quiz_mode.dart`, `world_progress.dart`, `world_map_screen.dart`, `quiz_screen.dart`, `quiz_result_screen.dart`, `seen_questions_store.dart`. Repaso de 10 o 20 preguntas con historial local y resultados educativos. | `review_selection_test.dart`, `review_mode_test.dart`. Cubren sesión, límites, reinicio del almacenamiento, reintento, abandono y ausencia de escrituras HTTP. Etapas 2 a 7 pendientes en el Pixel 10. |
| RNF-01 | Pendiente de validación | `android/`, `pubspec.yaml`, pantallas con límites de ancho, desplazamiento y botones que se ajustan al espacio disponible. | `world_map_scroll_test.dart`, `auth_screen_test.dart`, pruebas de repaso y compilación APK. Revisar legibilidad y scroll con el emulador en etapas 1 a 3. |
| RNF-02 | Cumplido | `lib/models/`, `lib/screens/`, `lib/services/`, `lib/data/` y `lib/widgets/`, con selección, persistencia y estado de pantalla separados. | Revisión de código y `flutter analyze`. |
| RNF-03 | Cumplido | `main.dart`, servicios, pantallas y `.gitignore`. Publishable key por `--dart-define`, mensajes de error, límites de espera y protecciones frente a doble envío. | `auth_*_test.dart`, `question_service_test.dart`, `progress_screen_test.dart`, `review_mode_test.dart`. Prueba de red opcional en la etapa 2. La sesión expirada con renovación fallida sigue pendiente en Android real. |
| RNF-04 | Cumplido | `question.dart`, `official_questions.dart`, migraciones `004` a `009`. Consistencia del banco, RLS por cuenta y validación de límites en la RPC. Los aciertos se calculan en Flutter. | Generador `--check`, `questions_data_test.dart`, `progress_service_test.dart`. Cotejo de titulares, filas y banco en la etapa 7. |
| RNF-05 | Pendiente de validación | `world.dart`, pantallas y `assets/animations/robot-login.riv`. Diseño espacial propio del proyecto, colores por mundo e iconos Material. | Revisar ambientación y robot durante las etapas 1 a 3. Falta documentación específica del origen o autorización del archivo Rive. |

La revisión del código cubrió navegación, transiciones asíncronas, `mounted`,
liberación de controladores y suscripciones, carga, errores y repetición de
toques. Android declara Internet en el manifiesto principal y la ruta PKCE
para recuperación. La firma de release está configurada con la clave debug.
Git ignora `build/`, `.dart_tool/`, `android/local.properties` y las claves de
firma en `android/`. No se requieren permisos adicionales para el repaso.

Las pruebas de login pueden emitir `RiveFile.import called before
RiveFile.initialize()`. El formulario se sigue probando y su fallback se
mantiene disponible. Gradle también avisa del uso del plugin Kotlin por
`rive_common` y del acceso nativo de Java. Comprueba la animación en Android
en la etapa 1.

## Preparar el Pixel 10 y el APK

Arranca el Pixel 10 en **Device Manager** de Android Studio. Abre
`D:\Flutter_Proyectos\retroquiz` en VS Code y usa su terminal PowerShell.
Comprueba el ID con `flutter devices` y sustituye `emulator-5554` si es distinto.
Conserva los datos de la instalación para probar la sesión guardada. Antes
de la primera sesión, guarda la salida de las consultas de la etapa 7 como
referencia para la comparación final.

```powershell
Set-Location 'D:\Flutter_Proyectos\retroquiz'
flutter pub get
flutter devices
$retroquizPublishableKey = [System.Net.NetworkCredential]::new(
    '', (Read-Host 'Publishable key de RetroQuiz' -AsSecureString)
).Password
try {
    flutter run -d emulator-5554 "--dart-define=SUPABASE_PUBLISHABLE_KEY=$retroquizPublishableKey"
} finally {
    Remove-Variable retroquizPublishableKey
}
```

Introduce la clave publicable `sb_publishable_` del proyecto en el prompt.
Si tienes que generar el APK, vuelve a introducirla y usa el modo deseado.

```powershell
$retroquizPublishableKey = [System.Net.NetworkCredential]::new(
    '', (Read-Host 'Publishable key de RetroQuiz' -AsSecureString)
).Password
try {
    flutter build apk --debug "--dart-define=SUPABASE_PUBLISHABLE_KEY=$retroquizPublishableKey"
    # Para una compilación optimizada con la firma debug del proyecto:
    flutter build apk --release "--dart-define=SUPABASE_PUBLISHABLE_KEY=$retroquizPublishableKey"
} finally {
    Remove-Variable retroquizPublishableKey
}
```

Los archivos quedan en `build/app/outputs/flutter-apk/app-debug.apk` y
`build/app/outputs/flutter-apk/app-release.apk`. La clave publicable se incluye
en el binario por diseño. La firma para publicación tendría que configurarse
por separado. Comprueba la autenticación y el banco en el APK configurado antes
de compartirlo para la entrega.

## Etapas de validación manual

1. **Cuenta principal.** Abre RetroQuiz y pulsa **Comenzar aventura**. Si aparece
   login, comprueba el robot y entra con la cuenta principal. En el mapa verifica
   el avatar, el total de referencia, **Polímata** y los seis récords de la
   consulta inicial. Desplázate por el mapa y confirma las dos opciones en
   cada tarjeta completada.
2. **Repaso de Planeta Volcánico.** Pulsa **Repasar mundo** y confirma el
   indicador de repaso, **Pregunta 1 de 10** y cuatro opciones. Responde bien
   una pregunta y mal otra, intenta tocar una segunda opción y comprueba que
   se mantenga la primera elección. Tras el error debe aparecer la respuesta
   correcta. Anota los enunciados mostrados, avanza hasta **Ver resultado** y
   verifica mundo, aciertos, errores, total de 10 y el mensaje de progreso.
   Pulsa **Volver al mapa** y coteja el total y el récord de Volcánico. Si
   quieres comprobar la recuperación de conexión, abre otro repaso sin red,
   reconecta cuando aparezca el error y pulsa **Reintentar carga**. Sal cuando
   se muestre la primera pregunta y anota solo ese enunciado.
3. **Repaso de Núcleo del Universo.** Confirma **Pregunta 1 de 20**. En la
   pregunta 10 debe seguir apareciendo **Avanzar**. Termina las 20 y verifica
   que la pantalla muestre el resultado educativo, con 20 como total. Regresa
   al mapa y coteja el récord de Núcleo, los puntos acumulados y el Polímata
   previo. No debería aparecer una pantalla de victoria durante el repaso.
4. **Repetición y reinicio.** Desde los resultados de un repaso, pulsa
   **Repasar de nuevo**. Compara los enunciados con lo que ya anotaste. Verifica
   que ningún enunciado aparezca dos veces en una partida. En una instalación
   que inicia el historial con este avance, quedan más de 20 preguntas nuevas
   tras las primeras etapas y deberían preferirse. Cierra la app sin cerrar
   sesión ni borrar sus datos, vuelve a abrirla desde el lanzador Android y
   pulsa **Comenzar aventura**. Comprueba la entrada directa al mapa, el total
   y Polímata. Abre un repaso y comprueba la preferencia con los enunciados
   anotados. Al agotarse el banco, se permite reutilizar preguntas entre partidas.
5. **Cuenta secundaria.** Cierra sesión desde el mapa, entra con la otra cuenta
   y coteja su total y el récord de Volcánico. Ese mundo debe tener
   **Repasar mundo** y **Mejorar récord**. Arcoíris puede estar desbloqueado
   por el umbral de 700 puntos, pero requiere completarlo para ofrecer repaso.
   Glacial y los siguientes deben seguir bloqueados. Comprueba que no aparezca
   Polímata. Abre el repaso de Volcánico y regresa al mapa antes de fin si basta
   para comprobar el acceso. Si abres **Mejorar récord**, sal antes de guardar.
6. **Demostración.** Cierra sesión y pulsa **Vista previa de mundos**. Comprueba
   el rótulo de demostración y que solo abre Planeta Volcánico. Completarla es
   opcional y muestra el aviso de demo en resultados. El mapa carece de avatar
   de cuenta, progreso autenticado y botones de repaso.
7. **Supabase.** Vuelve a ejecutar las consultas de lectura y compara con la
   salida inicial. Los seis mejores récords de la principal y el Volcánico de
   la secundaria deben conservar su valor. Espera 180 IDs únicos y seis
   categorías de 30. Compara las filas, `completed` y `version_fila` para detectar
   actualizaciones incluso con valores idénticos. La lectura de versión de fila
   usa `xmin` como evidencia complementaria en esta ventana de prueba.

## Consultas de la etapa 7

Copia localmente los UUID desde **Authentication > Users**. En **SQL Editor**
sustituye los dos marcadores de ejemplo, ejecuta las sentencias antes y después
de las etapas de Android y conserva las salidas localmente.

```sql
with cuentas (cuenta, user_id) as (
  values ('principal', '00000000-0000-0000-0000-000000000001'::uuid),
         ('secundaria', '00000000-0000-0000-0000-000000000002'::uuid)
)
select c.cuenta,
       exists (select 1 from auth.users u where u.id = c.user_id) as cuenta_existe,
       p.world_id, p.best_score, p.completed, p.xmin::text as version_fila,
       coalesce(sum(p.best_score) over (partition by c.cuenta), 0) as puntos_acumulados,
       coalesce(bool_or(p.world_id = 'core' and p.completed)
                over (partition by c.cuenta), false) as polimata
from cuentas c
left join public.world_progress p on p.user_id = c.user_id
order by c.cuenta,
         array_position(array['volcanic','rainbow','glacial','cosmic','neon','core'], p.world_id);

select count(*) as preguntas, count(distinct id) as ids_unicos
from public.question_bank;

select category, count(*) as preguntas
from public.question_bank
group by category
order by min(id);
```
