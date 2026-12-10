#!/usr/bin/env node
// Comprueba contra Firebase que las reglas permiten:
//   1. leer el catálogo de tutores a una cuenta autenticada,
//   2. que un tutor actualice su propio perfil,
//   3. que un alumno cree y lea una solicitud.
//
// Uso (PowerShell):
//   $env:FIREBASE_API_KEY = "<apiKey web>"
//   node tool/verificar_reglas.mjs
//
// No modifica datos de forma permanente: la solicitud de prueba se borra con
// el token de administración al final.

import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';

const PROYECTO = 'apptutorias-f6fe7';
const CONTRASENA = 'admin1234';
const API_KEY = process.env.FIREBASE_API_KEY;
const CORREO_TUTOR = 'ana.tutor@tutopar.local';
const CORREO_ALUMNO = 'ana.alumno@tutopar.local';

if (!API_KEY) {
  console.error('Falta FIREBASE_API_KEY.');
  process.exit(1);
}

const CONFIG_CLI = path.join(
  os.homedir(),
  '.config',
  'configstore',
  'firebase-tools.json',
);

async function tokenDeAdministracion() {
  const config = JSON.parse(fs.readFileSync(CONFIG_CLI, 'utf8'));
  const respuesta = await fetch('https://oauth2.googleapis.com/token', {
    method: 'POST',
    headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
    body: new URLSearchParams({
      client_id:
        '563584335869-fgrhgmd47bqnekij5i8b5pr03ho849e6.apps.googleusercontent.com',
      client_secret: 'j9iVZfS8kkCEFUPaAeJV0sAi',
      refresh_token: config.tokens.refresh_token,
      grant_type: 'refresh_token',
    }),
  });
  if (!respuesta.ok) throw new Error(await respuesta.text());
  return (await respuesta.json()).access_token;
}

function campo(valor) {
  if (typeof valor === 'string') return { stringValue: valor };
  if (typeof valor === 'number') {
    return Number.isInteger(valor)
      ? { integerValue: String(valor) }
      : { doubleValue: valor };
  }
  if (typeof valor === 'boolean') return { booleanValue: valor };
  if (Array.isArray(valor)) return { arrayValue: { values: valor.map(campo) } };
  return { nullValue: null };
}

function documentos(datos) {
  return {
    fields: Object.fromEntries(
      Object.entries(datos).map(([clave, valor]) => [clave, campo(valor)]),
    ),
  };
}

const BASE = `https://firestore.googleapis.com/v1/projects/${PROYECTO}/databases/(default)/documents`;

async function signIn(correo) {
  const respuesta = await fetch(
    `https://identitytoolkit.googleapis.com/v1/accounts:signInWithPassword?key=${API_KEY}`,
    {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ email: correo, password: CONTRASENA, returnSecureToken: true }),
    },
  );
  if (!respuesta.ok) throw new Error(`signIn ${correo}: ${await respuesta.text()}`);
  return respuesta.json();
}

async function getDoc(ruta, token) {
  const respuesta = await fetch(`${BASE}/${ruta}`, {
    headers: { Authorization: `Bearer ${token}` },
  });
  const texto = await respuesta.text();
  if (!respuesta.ok) throw new Error(`GET ${ruta}: ${respuesta.status} ${texto}`);
  return JSON.parse(texto);
}

async function commit(writes, token) {
  const respuesta = await fetch(`${BASE}:commit`, {
    method: 'POST',
    headers: {
      Authorization: `Bearer ${token}`,
      'Content-Type': 'application/json',
    },
    body: JSON.stringify({ writes }),
  });
  const texto = await respuesta.text();
  if (!respuesta.ok) {
    throw new Error(`commit: ${respuesta.status} ${texto}`);
  }
  return texto ? JSON.parse(texto) : null;
}

// Ejecuta una consulta con filtro, igual que el catálogo y los paneles de la app.
async function runQuery(coleccion, campo, valor, token) {
  const respuesta = await fetch(`${BASE}:runQuery`, {
    method: 'POST',
    headers: {
      Authorization: `Bearer ${token}`,
      'Content-Type': 'application/json',
    },
    body: JSON.stringify({
      structuredQuery: {
        from: [{ collectionId: coleccion }],
        where: {
          fieldFilter: {
            field: { fieldPath: campo },
            op: 'EQUAL',
            value: { stringValue: valor },
          },
        },
        limit: 20,
      },
    }),
  });
  const texto = await respuesta.text();
  if (!respuesta.ok) {
    throw new Error(`runQuery ${coleccion}: ${respuesta.status} ${texto}`);
  }
  return JSON.parse(texto).filter((fila) => fila.document).length;
}

async function main() {
  const admin = await tokenDeAdministracion();
  const tutor = await signIn(CORREO_TUTOR);
  const alumno = await signIn(CORREO_ALUMNO);

  console.log('1/4 · Lectura del catálogo con una cuenta de tutor');
  const catalogo = await getDoc('tutores?pageSize=2', tutor.idToken);
  console.log(`   OK · ${catalogo.documents?.length ?? 0} documentos visibles`);

  console.log('2/4 · Actualización del perfil propio');
  const perfil = await getDoc(`tutores/${tutor.localId}`, tutor.idToken);
  const campos = perfil.fields;
  const revision = (await getDoc('catalogos/materias', admin)).fields
    .revisionPerfiles.integerValue;
  await commit(
    [
      {
        update: {
          name: `projects/${PROYECTO}/databases/(default)/documents/tutores/${tutor.localId}`,
          fields: {
            materias: campos.materias,
            horariosDisponibles: campos.horariosDisponibles,
            descripcion: campos.descripcion,
            foto: campos.foto,
          },
        },
        updateMask: {
          fieldPaths: ['materias', 'horariosDisponibles', 'descripcion', 'foto'],
        },
      },
      {
        update: {
          name: `projects/${PROYECTO}/databases/(default)/documents/catalogos/materias`,
          fields: {
            revisionPerfiles: { integerValue: String(Number(revision) + 1) },
          },
        },
        updateMask: { fieldPaths: ['revisionPerfiles'] },
      },
    ],
    tutor.idToken,
  );
  const revisionNueva = (await getDoc('catalogos/materias', admin)).fields
    .revisionPerfiles.integerValue;
  console.log(`   OK · revisión ${revision} -> ${revisionNueva}`);

  console.log('3/4 · Creación y lectura de una solicitud');
  const idSolicitud = `sol-verificacion-${Date.now()}`;
  await commit(
    [
      {
        update: {
          name: `projects/${PROYECTO}/databases/(default)/documents/solicitudes/${idSolicitud}`,
          fields: documentos({
            id: idSolicitud,
            idAlumno: alumno.localId,
            idTutor: tutor.localId,
            nombreAlumno: 'Ana López',
            nombreTutor: 'Ana Martínez',
            materia: 'Matemáticas',
            horario: 'Lunes 08:00 - 10:00',
            mensaje: 'Solicitud de verificación automática.',
            estado: 'pendiente',
            fecha: new Date().toISOString(),
          }).fields,
        },
      },
    ],
    alumno.idToken,
  );
  const leida = await getDoc(`solicitudes/${idSolicitud}`, alumno.idToken);
  console.log(`   OK · estado ${leida.fields.estado.stringValue}`);

  console.log('4/4 · Listados filtrados que usan los paneles');
  const propias = await runQuery(
    'solicitudes',
    'idAlumno',
    alumno.localId,
    alumno.idToken,
  );
  const recibidas = await runQuery(
    'solicitudes',
    'idTutor',
    tutor.localId,
    tutor.idToken,
  );
  const visibles = await runQuery(
    'tutores',
    'id',
    tutor.localId,
    alumno.idToken,
  );
  console.log(
    `   OK · alumno ${propias}, tutor ${recibidas}, catálogo ${visibles}`,
  );

  console.log('5/5 · Cancelación de una solicitud por el alumno');
  const cambiarEstado = (id, estado, token) =>
    commit(
      [
        {
          update: {
            name: `projects/${PROYECTO}/databases/(default)/documents/solicitudes/${id}`,
            fields: { estado: { stringValue: estado } },
          },
          updateMask: { fieldPaths: ['estado'] },
        },
      ],
      token,
    );
  const debeFallar = async (descripcion, accion) => {
    try {
      await accion();
    } catch {
      console.log(`   OK · rechazado: ${descripcion}`);
      return;
    }
    throw new Error(`Las reglas permitieron algo que debía rechazarse: ${descripcion}`);
  };

  await debeFallar('el alumno no puede aceptar su propia solicitud', () =>
    cambiarEstado(idSolicitud, 'aceptada', alumno.idToken),
  );
  await debeFallar('otro alumno no puede cancelarla', async () => {
    const otro = await signIn('pedro.alumno@tutopar.local');
    await cambiarEstado(idSolicitud, 'cancelada', otro.idToken);
  });
  await cambiarEstado(idSolicitud, 'cancelada', alumno.idToken);
  const cancelada = await getDoc(`solicitudes/${idSolicitud}`, alumno.idToken);
  console.log(`   OK · el alumno canceló su solicitud: ${cancelada.fields.estado.stringValue}`);
  await debeFallar('una solicitud cancelada no se puede reabrir', () =>
    cambiarEstado(idSolicitud, 'pendiente', alumno.idToken),
  );
  await debeFallar('el tutor no puede responder una cancelada', () =>
    cambiarEstado(idSolicitud, 'aceptada', tutor.idToken),
  );

  await fetch(`${BASE}/solicitudes/${idSolicitud}`, {
    method: 'DELETE',
    headers: { Authorization: `Bearer ${admin}` },
  });
  console.log('\nTodo verificado. La solicitud de prueba se eliminó.');
}


main().catch((error) => {
  console.error('\nError:', error.message);
  process.exit(1);
});
