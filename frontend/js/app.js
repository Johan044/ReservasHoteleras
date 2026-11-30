// Navegacion, sesion y tablero de inicio

let SESION = null;               // usuario autenticado (GET /api/auth/me)
const modal = () => bootstrap.Modal.getOrCreateInstance(document.getElementById('modal'));

function abrirModal(titulo, html) {
  document.getElementById('modal-titulo').textContent = titulo;
  document.getElementById('modal-cuerpo').innerHTML = html;
  modal().show();
}

function puede(...roles) { return SESION && roles.includes(SESION.rol); }

// Oculta lo que el rol no puede usar (la API igual lo valida)
function aplicarRoles() {
  document.querySelectorAll('[data-roles]').forEach(el => {
    el.classList.toggle('d-none', !el.dataset.roles.split(' ').includes(SESION.rol));
  });
}

const CARGAR = {
  inicio: cargarInicio,
  reservas: cargarReservas,
  nueva: prepararNuevaReserva,
  estadias: cargarEstadias,
  huespedes: () => cargarCrud('huespedes'),
  habitaciones: () => cargarCrud('habitaciones'),
  tipos: () => cargarCrud('tipos'),
  servicios: () => cargarCrud('servicios'),
  pagos: () => cargarCrud('pagos'),
  reportes: prepararReportes,
};

function mostrarSeccion() {
  const visibles = [...document.querySelectorAll('#menu li:not(.d-none) a')].map(a => a.hash.slice(1));
  let nombre = location.hash.slice(1);
  if (!visibles.includes(nombre)) nombre = visibles[0];
  document.getElementById('alertas').innerHTML = '';
  document.querySelectorAll('.seccion').forEach(s => s.classList.toggle('activa', s.id === 'sec-' + nombre));
  document.querySelectorAll('#menu a').forEach(a => a.classList.toggle('active', a.hash === '#' + nombre));
  // En celular el menu se cierra al elegir una seccion
  const menu = document.getElementById('navegacion');
  if (menu && menu.classList.contains('show')) bootstrap.Collapse.getOrCreateInstance(menu).hide();
  window.scrollTo(0, 0);
  CARGAR[nombre]().catch(alertaError);
}

async function cargarInicio() {
  const d = await api('GET', '/api/dashboard');
  const items = [
    ['Habitaciones', d.total_habitaciones], ['Disponibles', d.habitaciones_disponibles],
    ['Ocupadas', d.habitaciones_ocupadas], ['En mantenimiento', d.habitaciones_mantenimiento],
    ['Reservas pendientes', d.reservas_pendientes], ['Reservas confirmadas', d.reservas_confirmadas],
    ['Estadías activas', d.estadias_activas],
  ];
  document.getElementById('indicadores').innerHTML = items.map(([t, v]) =>
    `<div class="col-6 col-md-4 col-xl-3"><div class="indicador-tarjeta"><div class="indicador-titulo">${t}</div><div class="indicador">${v}</div></div></div>`).join('');
}

(async function iniciar() {
  try {
    SESION = await api('GET', '/api/auth/me');
  } catch (_) { location.href = '/login'; return; }
  document.getElementById('sesion-usuario').textContent = `${SESION.usuario} · ${SESION.rol}`;
  aplicarRoles();
  window.addEventListener('hashchange', mostrarSeccion);
  mostrarSeccion();
})();
