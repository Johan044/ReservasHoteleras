// Cliente de la API REST. Toda la informacion viene de FastAPI (nunca de
// localStorage ni de datos simulados). Los errores muestran el campo
// "message" que devuelve la API (incluye los RAISE EXCEPTION de PostgreSQL).

async function api(metodo, url, cuerpo) {
  const opciones = { method: metodo, headers: {}, credentials: 'same-origin' };
  if (cuerpo !== undefined) {
    opciones.headers['Content-Type'] = 'application/json';
    opciones.body = JSON.stringify(cuerpo);
  }
  const resp = await fetch(url, opciones);
  if (resp.status === 204) return null;
  let datos = null;
  try { datos = await resp.json(); } catch (_) { /* respuesta sin cuerpo */ }
  if (!resp.ok) {
    if (resp.status === 401 && !url.startsWith('/api/auth/')) { location.href = '/login'; }
    const error = new Error(datos && datos.message ? datos.message : `Error HTTP ${resp.status}`);
    error.status = resp.status;
    error.datos = datos;
    throw error;
  }
  return datos;
}

// Alerta de Bootstrap con el mensaje real de la API
function alerta(mensaje, tipo = 'success') {
  const caja = document.getElementById('alertas');
  caja.innerHTML = '';                       // solo se muestra el ultimo mensaje
  const div = document.createElement('div');
  div.className = `alert alert-${tipo} alert-dismissible fade show shadow-sm`;
  div.setAttribute('role', 'alert');
  div.innerHTML = `<span></span><button type="button" class="btn-close" data-bs-dismiss="alert"></button>`;
  div.querySelector('span').textContent = mensaje;
  caja.prepend(div);
  if (tipo === 'success') setTimeout(() => div.remove(), 5000);
}

function alertaError(error) {
  const codigo = error.status ? `HTTP ${error.status}: ` : '';
  alerta(codigo + error.message, 'danger');
}

// Formatos
const moneda = new Intl.NumberFormat('es-CO', { style: 'currency', currency: 'COP', maximumFractionDigits: 0 });
function dinero(v) { return v === null || v === undefined ? '' : moneda.format(v); }
function fecha(v) { return v ? `<span class="text-nowrap">${String(v).slice(0, 10)}</span>` : ''; }
function fechaHora(v) { return v ? new Date(v).toLocaleString('es-CO', { dateStyle: 'short', timeStyle: 'short' }) : ''; }
function esc(v) {
  return String(v ?? '').replace(/[&<>"']/g, c => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));
}
const COLOR_ESTADO = {
  pendiente: 'warning text-dark', confirmada: 'primary', 'en curso': 'success', finalizada: 'secondary',
  cancelada: 'danger', disponible: 'success', ocupada: 'primary', mantenimiento: 'warning text-dark',
  activa: 'success',
};
function badge(estado) { return `<span class="badge bg-${COLOR_ESTADO[estado] || 'light text-dark'}">${esc(estado)}</span>`; }

// Tabla generica: columnas = [{titulo, valor: fila => html}]
function tablaHTML(filas, columnas) {
  if (!filas.length) return '<p class="text-secondary">Sin registros.</p>';
  const cab = columnas.map(c => `<th>${esc(c.titulo)}</th>`).join('');
  const cuerpo = filas.map(f => '<tr>' + columnas.map(c => `<td>${c.valor(f)}</td>`).join('') + '</tr>').join('');
  return `<div class="table-responsive"><table class="table table-sm table-hover bg-white"><thead><tr>${cab}</tr></thead><tbody>${cuerpo}</tbody></table></div>`;
}

// Tabla a partir de las llaves de un JSON (reportes)
function tablaAuto(filas) {
  if (!filas.length) return '<p class="text-secondary">Sin resultados.</p>';
  const llaves = Object.keys(filas[0]);
  return tablaHTML(filas, llaves.map(k => ({ titulo: k, valor: f => esc(Array.isArray(f[k]) ? f[k].join(', ') : f[k]) })));
}

function datosFormulario(form) {
  const datos = {};
  new FormData(form).forEach((v, k) => { datos[k] = v; });
  return datos;
}
