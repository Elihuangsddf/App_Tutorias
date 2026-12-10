#!/usr/bin/env node
// Carga cuentas y datos de demostración en el proyecto Firebase de TutoPar.
//
// Uso (PowerShell):
//   $env:FIREBASE_API_KEY = "<apiKey web>"
//   node tool/seed_demo.mjs
//
// Requisitos:
//   - Haber ejecutado `firebase login` con una cuenta con permisos en el
//     proyecto apptutorias-f6fe7.
//   - La API key web se obtiene de lib/firebase_options.dart (no se guarda aquí).
//
// El script usa la API de Identity Toolkit para crear o actualizar las cuentas
// con la contraseña común de la demo y la API REST de Firestore con el token de
// la CLI, que tiene permisos de administración y no consume lecturas de las
// reglas públicas.

import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';

const PROYECTO = 'apptutorias-f6fe7';
const CONTRASENA = 'admin1234';
const API_KEY = process.env.FIREBASE_API_KEY;

if (!API_KEY) {
  console.error('Falta FIREBASE_API_KEY. Usa la apiKey web de lib/firebase_options.dart.');
  process.exit(1);
}

const CONFIG_CLI = path.join(
  os.homedir(),
  '.config',
  'configstore',
  'firebase-tools.json',
);
const CLIENTE_CLI =
  '563584335869-fgrhgmd47bqnekij5i8b5pr03ho849e6.apps.googleusercontent.com';
const SECRETO_CLI = 'j9iVZfS8kkCEFUPaAeJV0sAi';

async function tokenDeAdministracion() {
  if (!fs.existsSync(CONFIG_CLI)) {
    throw new Error('No existe la sesión de Firebase CLI. Ejecuta firebase login.');
  }
  const config = JSON.parse(fs.readFileSync(CONFIG_CLI, 'utf8'));
  const refresco = config?.tokens?.refresh_token;
  if (!refresco) {
    throw new Error('La sesión de Firebase CLI no tiene refresh_token.');
  }
  const respuesta = await fetch('https://oauth2.googleapis.com/token', {
    method: 'POST',
    headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
    body: new URLSearchParams({
      client_id: CLIENTE_CLI,
      client_secret: SECRETO_CLI,
      refresh_token: refresco,
      grant_type: 'refresh_token',
    }),
  });
  if (!respuesta.ok) {
    throw new Error(`No se pudo renovar el token: ${respuesta.status} ${await respuesta.text()}`);
  }
  const datos = await respuesta.json();
  return datos.access_token;
}

let token;

async function pedir(url, opciones = {}) {
  const respuesta = await fetch(url, {
    ...opciones,
    headers: {
      Authorization: `Bearer ${token}`,
      'Content-Type': 'application/json',
      ...(opciones.headers ?? {}),
    },
  });
  const texto = await respuesta.text();
  if (!respuesta.ok) {
    throw new Error(`${opciones.method ?? 'GET'} ${url} -> ${respuesta.status}: ${texto}`);
  }
  return texto ? JSON.parse(texto) : null;
}

function campo(valor) {
  if (typeof valor === 'string') return { stringValue: valor };
  if (typeof valor === 'number') {
    return Number.isInteger(valor)
      ? { integerValue: String(valor) }
      : { doubleValue: valor };
  }
  if (typeof valor === 'boolean') return { booleanValue: valor };
  if (valor === null) return { nullValue: null };
  if (Array.isArray(valor)) {
    return { arrayValue: { values: valor.map(campo) } };
  }
  if (typeof valor === 'object') {
    return {
      mapValue: {
        fields: Object.fromEntries(
          Object.entries(valor).map(([clave, dato]) => [clave, campo(dato)]),
        ),
      },
    };
  }
  throw new Error(`Tipo no admitido: ${typeof valor}`);
}

function documentos(valor) {
  return { fields: Object.fromEntries(Object.entries(valor).map(([k, v]) => [k, campo(v)])) };
}

async function leerDocumento(rutaDocumento) {
  try {
    return await pedir(
      `https://firestore.googleapis.com/v1/projects/${PROYECTO}/databases/(default)/documents/${rutaDocumento}`,
    );
  } catch {
    return null;
  }
}

async function escribirDocumento(rutaDocumento, datos) {
  await pedir(
    `https://firestore.googleapis.com/v1/projects/${PROYECTO}/databases/(default)/documents/${rutaDocumento}`,
    { method: 'PATCH', body: JSON.stringify(documentos(datos)) },
  );
}

async function buscarCuenta(correo) {
  const respuesta = await pedir(
    `https://identitytoolkit.googleapis.com/v1/projects/${PROYECTO}/accounts:lookup`,
    { method: 'POST', body: JSON.stringify({ email: [correo] }) },
  );
  return respuesta.users?.[0] ?? null;
}

async function crearOActualizarCuenta(correo, nombre) {
  const existente = await buscarCuenta(correo);
  if (existente) {
    await pedir(
      `https://identitytoolkit.googleapis.com/v1/projects/${PROYECTO}/accounts:update`,
      {
        method: 'POST',
        body: JSON.stringify({
          localId: existente.localId,
          password: CONTRASENA,
          displayName: nombre,
          disableUser: false,
        }),
      },
    );
    return existente.localId;
  }

  const respuesta = await fetch(
    `https://identitytoolkit.googleapis.com/v1/accounts:signUp?key=${API_KEY}`,
    {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({
        email: correo,
        password: CONTRASENA,
        displayName: nombre,
        returnSecureToken: true,
      }),
    },
  );
  const texto = await respuesta.text();
  if (!respuesta.ok) {
    throw new Error(`No se pudo crear ${correo}: ${respuesta.status} ${texto}`);
  }
  return JSON.parse(texto).localId;
}

const tutores = [
  {
    correo: 'ana.tutor@tutopar.local',
    nombre: 'Ana Martínez',
    materias: ['Matemáticas', 'Algebra Lineal'],
    calificacion: 4.9,
    horarios: ['Lunes 08:00 - 10:00', 'Miércoles 16:00 - 18:00'],
    descripcion:
      'Estudiante de Ingeniería en Sistemas. Te ayudo a ordenar los temas, resolver ejercicios y preparar exámenes sin memorizar de más.',
    foto: 'assets/images/tutores/ana_martinez.jpg',
  },
  {
    correo: 'luis.tutor@tutopar.local',
    nombre: 'Luis Hernández',
    materias: ['Programación Móvil', 'POO'],
    calificacion: 4.7,
    horarios: ['Martes 10:00 - 12:00', 'Jueves 18:00 - 20:00'],
    descripcion:
      'Me enfoco en proyectos prácticos: pantallas, navegación, estado y errores comunes en Flutter y en programación orientada a objetos.',
    foto: 'assets/images/tutores/luis_hernandez.jpg',
  },
  {
    correo: 'sofia.tutor@tutopar.local',
    nombre: 'Sofía Ramírez',
    materias: ['Programación Web', 'Inteligencia de Negocios'],
    calificacion: 4.8,
    horarios: ['Lunes 16:00 - 18:00', 'Viernes 09:00 - 11:00'],
    descripcion:
      'Te apoyo con HTML, CSS, JavaScript y con la parte de análisis de datos para tus proyectos de negocio.',
    foto: 'assets/images/tutores/sofia_ramirez.jpg',
  },
  {
    correo: 'diego.tutor@tutopar.local',
    nombre: 'Diego Torres',
    materias: ['Algebra Lineal', 'Matemáticas'],
    calificacion: 4.5,
    horarios: ['Miércoles 12:00 - 14:00', 'Viernes 16:00 - 18:00'],
    descripcion:
      'Prefiero resolver dudas con ejemplos y después dejar ejercicios cortos para practicar. Sin prisas y sin juicios.',
    foto: '',
  },
  {
    correo: 'valeria.tutor@tutopar.local',
    nombre: 'Valeria Cruz',
    materias: ['Administración de Equipos TI', 'Inteligencia de Negocios'],
    calificacion: 4.6,
    horarios: ['Martes 08:00 - 10:00', 'Jueves 14:00 - 16:00'],
    descripcion:
      'Ayudo a organizar equipos, documentar procesos y conectar la teoría de administración con casos reales.',
    foto: '',
  },
  {
    correo: 'jorge.tutor@tutopar.local',
    nombre: 'Jorge Mendoza',
    materias: ['POO', 'Programación Web'],
    calificacion: 4.4,
    horarios: ['Lunes 10:00 - 12:00', 'Miércoles 18:00 - 20:00'],
    descripcion:
      'Clases con ejemplos pequeños y mucha práctica. Podemos repasar desde clases y objetos hasta formularios web.',
    foto: '',
  },
  {
    correo: 'lucia.tutor@tutopar.local',
    nombre: 'Lucía Ortiz',
    materias: ['Programación Móvil', 'Programación Web'],
    calificacion: 4.9,
    horarios: ['Viernes 16:00 - 18:00', 'Sábado 10:00 - 12:00'],
    descripcion:
      'Me gusta acompañar el proyecto final: revisar la estructura, corregir errores y dejar el código entendible.',
    foto: '',
  },
];

const alumnos = [
  { correo: 'ana.alumno@tutopar.local', nombre: 'Ana López' },
  { correo: 'pedro.alumno@tutopar.local', nombre: 'Pedro Sánchez' },
  { correo: 'maria.alumno@tutopar.local', nombre: 'María Fernández' },
  { correo: 'jorge.alumno@tutopar.local', nombre: 'Jorge Ramírez' },
  { correo: 'lucia.alumno@tutopar.local', nombre: 'Lucía Gómez' },
];

const solicitudes = [
  {
    id: 'sol-demo-001',
    alumno: 'ana.alumno@tutopar.local',
    tutor: 'ana.tutor@tutopar.local',
    materia: 'Matemáticas',
    horario: 'Lunes 08:00 - 10:00',
    mensaje: 'Hola, tengo dudas con los ejercicios de límites. ¿Podemos repasarlos?',
    estado: 'pendiente',
    fecha: '2026-12-09T16:10:00.000Z',
  },
  {
    id: 'sol-demo-002',
    alumno: 'pedro.alumno@tutopar.local',
    tutor: 'luis.tutor@tutopar.local',
    materia: 'Programación Móvil',
    horario: 'Martes 10:00 - 12:00',
    mensaje: 'Necesito ayuda con la navegación entre pantallas y el estado de mi proyecto.',
    estado: 'aceptada',
    fecha: '2026-12-08T18:30:00.000Z',
  },
  {
    id: 'sol-demo-003',
    alumno: 'maria.alumno@tutopar.local',
    tutor: 'sofia.tutor@tutopar.local',
    materia: 'Programación Web',
    horario: 'Lunes 16:00 - 18:00',
    mensaje: 'Quiero mejorar el diseño responsive de mi página y revisar el formulario.',
    estado: 'pendiente',
    fecha: '2026-12-09T14:05:00.000Z',
  },
  {
    id: 'sol-demo-004',
    alumno: 'jorge.alumno@tutopar.local',
    tutor: 'diego.tutor@tutopar.local',
    materia: 'Algebra Lineal',
    horario: 'Miércoles 12:00 - 14:00',
    mensaje: 'Me cuestan las matrices y los determinantes. ¿Tienes espacio esta semana?',
    estado: 'rechazada',
    fecha: '2026-12-07T20:15:00.000Z',
  },
  {
    id: 'sol-demo-005',
    alumno: 'lucia.alumno@tutopar.local',
    tutor: 'valeria.tutor@tutopar.local',
    materia: 'Administración de Equipos TI',
    horario: 'Martes 08:00 - 10:00',
    mensaje: 'Voy a exponer sobre liderazgo de equipos y quiero ordenar mis ideas.',
    estado: 'pendiente',
    fecha: '2026-12-09T13:40:00.000Z',
  },
  {
    id: 'sol-demo-006',
    alumno: 'ana.alumno@tutopar.local',
    tutor: 'sofia.tutor@tutopar.local',
    materia: 'Inteligencia de Negocios',
    horario: 'Viernes 09:00 - 11:00',
    mensaje: 'Necesito revisar el tablero de indicadores para la entrega final.',
    estado: 'aceptada',
    fecha: '2026-12-06T17:20:00.000Z',
  },
  {
    id: 'sol-demo-007',
    alumno: 'pedro.alumno@tutopar.local',
    tutor: 'jorge.tutor@tutopar.local',
    materia: 'POO',
    horario: 'Lunes 10:00 - 12:00',
    mensaje: 'Tengo un error con la herencia y las interfaces. ¿Me ayudas a encontrarlo?',
    estado: 'pendiente',
    fecha: '2026-12-09T11:00:00.000Z',
  },
];

async function main() {
  token = await tokenDeAdministracion();

  console.log('1/4 · Cuentas de Firebase Auth');
  const adminUid = await crearOActualizarCuenta(
    'admin@tutopar.local',
    'Administrador TutoPar',
  );
  const uidsTutores = new Map();
  for (const tutor of tutores) {
    const uid = await crearOActualizarCuenta(tutor.correo, tutor.nombre);
    uidsTutores.set(tutor.correo, uid);
    console.log(`   tutor ${tutor.correo} -> ${uid}`);
  }
  const uidsAlumnos = new Map();
  for (const alumno of alumnos) {
    const uid = await crearOActualizarCuenta(alumno.correo, alumno.nombre);
    uidsAlumnos.set(alumno.correo, uid);
    console.log(`   alumno ${alumno.correo} -> ${uid}`);
  }

  console.log('2/4 · Perfiles en Firestore');
  await escribirDocumento(`usuarios/${adminUid}`, {
    id: adminUid,
    nombre: 'Administrador TutoPar',
    correo: 'admin@tutopar.local',
    rol: 'administrador',
  });
  await escribirDocumento(`admins/${adminUid}`, { fecha: new Date().toISOString() });

  for (const tutor of tutores) {
    const uid = uidsTutores.get(tutor.correo);
    await escribirDocumento(`usuarios/${uid}`, {
      id: uid,
      nombre: tutor.nombre,
      correo: tutor.correo,
      rol: 'tutor',
    });
    await escribirDocumento(`tutores/${uid}`, {
      id: uid,
      nombre: tutor.nombre,
      materias: tutor.materias,
      calificacion: tutor.calificacion,
      horariosDisponibles: tutor.horarios,
      descripcion: tutor.descripcion,
      foto: tutor.foto,
    });
  }

  for (const alumno of alumnos) {
    const uid = uidsAlumnos.get(alumno.correo);
    await escribirDocumento(`usuarios/${uid}`, {
      id: uid,
      nombre: alumno.nombre,
      correo: alumno.correo,
      rol: 'alumno',
    });
  }

  console.log('3/4 · Solicitudes de ejemplo');
  for (const solicitud of solicitudes) {
    await escribirDocumento(`solicitudes/${solicitud.id}`, {
      id: solicitud.id,
      idAlumno: uidsAlumnos.get(solicitud.alumno),
      idTutor: uidsTutores.get(solicitud.tutor),
      nombreAlumno: alumnos.find((a) => a.correo === solicitud.alumno).nombre,
      nombreTutor: tutores.find((t) => t.correo === solicitud.tutor).nombre,
      materia: solicitud.materia,
      horario: solicitud.horario,
      mensaje: solicitud.mensaje,
      estado: solicitud.estado,
      fecha: solicitud.fecha,
    });
  }

  console.log('4/4 · Revisión del catálogo');
  const catalogo = await leerDocumento('catalogos/materias');
  const revision =
    Number(catalogo?.fields?.revisionPerfiles?.integerValue ?? 0) + 1;
  await escribirDocumento('catalogos/materias', {
    nombres: catalogo?.fields?.nombres?.arrayValue?.values?.map(
      (v) => v.stringValue,
    ) ?? [],
    revisionPerfiles: revision,
  });

  console.log('\nListo.');
  console.log(`Admin:        admin@tutopar.local / ${CONTRASENA}`);
  console.log(`Tutores:      ${tutores.length} cuentas`);
  console.log(`Alumnos:      ${alumnos.length} cuentas`);
  console.log(`Solicitudes:  ${solicitudes.length}`);
  console.log(`Contraseña:   ${CONTRASENA}`);
}

main().catch((error) => {
  console.error('\nError:', error.message);
  process.exit(1);
});
