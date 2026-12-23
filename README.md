# Cortes Lucy

Aplicación móvil **100% offline** en Flutter para el registro, control e historial de cortes de caja (turnos **Matutino** y **Vespertino**) de una tienda de abarrotes.

## Características principales

- **Captura de cortes de caja:** conteo de billetes por denominación (`$20` a `$1,000`), totales de monedas (`$0.50` a `$10`), registro de gastos por proveedor y cálculo automático de ventas y balance general.
- **Almacenamiento local SQLite:** base de datos normalizada en 6 tablas con llaves foráneas, transacciones atómicas e índices por fecha.
- **Dashboard semanal e historial:** resumen por día, semana y mes, con filtros por fecha y gráficas.
- **Reportes en PDF:** generación y compartición de comprobantes detallados por corte.
- **Modo claro y oscuro** y gestión de catálogos de encargados y proveedores.

## Requisitos

- Flutter SDK (Dart `^3.13.5`)
- Android Studio / Xcode para compilar en dispositivo o emulador

## Ejecución local

```bash
flutter pub get
flutter test
flutter run
```

## Seguridad y privacidad

- Todos los datos se almacenan localmente en el dispositivo (`sqflite`); la app no envía información a servidores externos.
- Las consultas SQL utilizan parámetros preparados y escape de comodines en búsquedas `LIKE`.
- El respaldo automático no cifrado de Android está desactivado (`android:allowBackup="false"`).
- Nunca subas archivos de firma (`*.jks`, `*.keystore`, `key.properties`), archivos `.env` ni bases de datos `.db` al repositorio.
