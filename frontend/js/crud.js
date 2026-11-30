// CRUD generico de las cinco entidades (R2). Cada entidad declara su URL,
// sus columnas y su formulario. Las validaciones reales las hace la API y
// PostgreSQL: aqui solo se muestran sus mensajes.

const ENTIDADES = {
  huespedes: {
    titulo: 'Huéspedes', url: '/api/huespedes', pk: 'id_huesped', escribe: ['recepcionista'],
    columnas: [['id_huesped', 'ID'], ['tipo_documento', 'Doc.'], ['numero_documento', 'Número'], ['nombres', 'Nombres'],
               ['apellidos', 'Apellidos'], ['correo', 'Correo'], ['telefono', 'Teléfono'], ['pais_origen', 'País']],
    campos: [['tipo_documento', 'Tipo de documento', 'select', ['CC', 'CE', 'PA', 'TI']], ['numero_documento', 'Número'],
             ['nombres', 'Nombres'], ['apellidos', 'Apellidos'], ['correo', 'Correo', 'email'],
             ['telefono', 'Teléfono', 'text', null, true], ['pais_origen', 'País de origen']],
    extra: f => `<button class="btn btn-sm btn-outline-secondary" onclick="verHistorialHuesped(${f.id_huesped})">Reservas</button>`,
  },
  tipos: {
    titulo: 'Tipos de habitación y tarifas', url: '/api/tipos-habitacion', pk: 'id_tipo', escribe: ['administrador'],
    columnas: [['id_tipo', 'ID'], ['nombre', 'Nombre'], ['capacidad_maxima', 'Capacidad'], ['tarifa_noche', 'Tarifa por noche', dinero]],
    campos: [['nombre', 'Nombre'], ['capacidad_maxima', 'Capacidad máxima (1 a 6)', 'number'], ['tarifa_noche', 'Tarifa por noche', 'number']],
  },
  habitaciones: {
    titulo: 'Habitaciones', url: '/api/habitaciones', pk: 'id_habitacion', escribe: ['administrador'],
    columnas: [['id_habitacion', 'ID'], ['numero', 'Número'], ['piso', 'Piso'], ['tipo', 'Tipo'], ['capacidad', 'Capacidad'],
               ['tarifa', 'Tarifa', dinero], ['estado', 'Estado', badge]],
    campos: [['numero', 'Número'], ['piso', 'Piso', 'number'], ['id_tipo', 'Tipo', 'select-tipo'],
             ['estado', 'Estado (RF-05)', 'select', ['disponible', 'mantenimiento']]],
  },
  servicios: {
    titulo: 'Servicios adicionales', url: '/api/servicios', pk: 'id_servicio', escribe: ['administrador'],
    columnas: [['id_servicio', 'ID'], ['nombre', 'Nombre'], ['categoria', 'Categoría'], ['precio', 'Precio', dinero]],
    campos: [['nombre', 'Nombre'], ['categoria', 'Categoría'], ['precio', 'Precio', 'number']],
  },
  pagos: {
    titulo: 'Pagos', url: '/api/pagos', pk: 'id_pago', escribe: ['recepcionista'],
    columnas: [['id_pago', 'ID'], ['id_reserva', 'Reserva'], ['fecha', 'Fecha', fechaHora], ['valor', 'Valor', dinero],
               ['medio', 'Medio'], ['concepto', 'Concepto']],
    campos: [['id_reserva', 'Reserva', 'number', null, false, true], ['valor', 'Valor', 'number'],
             ['medio', 'Medio', 'select', ['efectivo', 'tarjeta', 'transferencia']],
             ['concepto', 'Concepto', 'select', ['anticipo', 'final']]],
  },
};
let TIPOS_CACHE = [];

async function cargarCrud(nombre) {
  const cfg = ENTIDADES[nombre];
  const cont = document.querySelector(`.crud[data-entidad="${nombre}"]`);
  let filas = await api('GET', cfg.url);
  if (nombre === 'habitaciones' || nombre === 'tipos') TIPOS_CACHE = await api('GET', '/api/tipos-habitacion');
  if (nombre === 'habitaciones') {          // une cada habitacion con su tipo para mostrar capacidad y tarifa
    const porId = Object.fromEntries(TIPOS_CACHE.map(t => [t.id_tipo, t]));
    filas = filas.map(h => ({ ...h, tipo: porId[h.id_tipo]?.nombre, capacidad: porId[h.id_tipo]?.capacidad_maxima,
                              tarifa: porId[h.id_tipo]?.tarifa_noche }));
  }
  const escribe = puede(...cfg.escribe);
  const columnas = cfg.columnas.map(([k, t, fmt]) => ({ titulo: t, valor: f => fmt ? fmt(f[k]) : esc(f[k]) }));
  if (escribe || cfg.extra) {
    columnas.push({ titulo: 'Acciones', valor: f => `<div class="acciones">${escribe ? `
      <button class="btn btn-sm btn-outline-primary" onclick='editarCrud("${nombre}", ${f[cfg.pk]})'>Editar</button>
      <button class="btn btn-sm btn-outline-danger" onclick='eliminarCrud("${nombre}", ${f[cfg.pk]})'>Eliminar</button>` : ''}
      ${cfg.extra ? cfg.extra(f) : ''}</div>` });
  }
  cont.innerHTML = `
    <div class="d-flex flex-wrap gap-2 justify-content-between align-items-center mb-3">
      <h1 class="titulo-seccion mb-0">${cfg.titulo}</h1>
      <div class="d-flex gap-2">
        <input class="form-control form-control-sm" placeholder="Buscar" oninput="filtrarTabla(this)">
        ${escribe ? `<button class="btn btn-sm btn-primary" onclick='editarCrud("${nombre}")'>Nuevo</button>` : ''}
      </div>
    </div>${tablaHTML(filas, columnas)}`;
}

function filtrarTabla(input) {
  const texto = input.value.toLowerCase();
  input.closest('.seccion').querySelectorAll('tbody tr').forEach(tr => {
    tr.classList.toggle('d-none', !tr.textContent.toLowerCase().includes(texto));
  });
}

// Formulario de crear (id vacio) o editar (id con valor)
async function editarCrud(nombre, id) {
  const cfg = ENTIDADES[nombre];
  const fila = id ? await api('GET', `${cfg.url}/${id}`).catch(e => { alertaError(e); throw e; }) : {};
  if (!TIPOS_CACHE.length) TIPOS_CACHE = await api('GET', '/api/tipos-habitacion');
  const campos = cfg.campos.filter(c => !(id && c[5])).map(([k, etiqueta, tipo = 'text', opciones, opcional]) => {
    const v = fila[k] ?? '';
    let control;
    if (tipo === 'select') {
      control = `<select class="form-select" name="${k}">${opciones.map(o => `<option ${o == v ? 'selected' : ''}>${o}</option>`).join('')}</select>`;
    } else if (tipo === 'select-tipo') {
      control = `<select class="form-select" name="${k}">${TIPOS_CACHE.map(t => `<option value="${t.id_tipo}" ${t.id_tipo == v ? 'selected' : ''}>${esc(t.nombre)}</option>`).join('')}</select>`;
    } else {
      control = `<input class="form-control" name="${k}" type="${tipo}" step="any" value="${esc(v)}" ${opcional ? '' : 'required'}>`;
    }
    return `<div class="col-12 col-md-6"><label class="form-label">${etiqueta}</label>${control}</div>`;
  }).join('');
  abrirModal(`${id ? 'Editar' : 'Nuevo'} · ${cfg.titulo}`,
    `<form id="form-crud" class="row g-2">${campos}<div class="col-12 mt-3"><button class="btn btn-primary">Guardar</button></div></form>`);
  document.getElementById('form-crud').addEventListener('submit', async (e) => {
    e.preventDefault();
    const datos = datosFormulario(e.target);
    for (const [k, , tipo] of cfg.campos) {
      if (datos[k] === '') datos[k] = null;
      else if ((tipo === 'number' || tipo === 'select-tipo') && datos[k] !== undefined) datos[k] = Number(datos[k]);
    }
    try {
      await api(id ? 'PUT' : 'POST', id ? `${cfg.url}/${id}` : cfg.url, datos);
      modal().hide();
      alerta(id ? 'Registro actualizado' : 'Registro creado');
      cargarCrud(nombre);
    } catch (err) { alertaError(err); }
  });
}

async function eliminarCrud(nombre, id) {
  const cfg = ENTIDADES[nombre];
  abrirModal('Eliminar', `<p>¿Eliminar el registro ${id} de ${cfg.titulo.toLowerCase()}?</p>
    <button class="btn btn-danger" id="btn-si-eliminar">Eliminar</button>`);
  document.getElementById('btn-si-eliminar').onclick = async () => {
    try {
      await api('DELETE', `${cfg.url}/${id}`);
      modal().hide();
      alerta('Registro eliminado');
      cargarCrud(nombre);
    } catch (err) { modal().hide(); alertaError(err); }
  };
}

async function verHistorialHuesped(id) {
  try {
    const filas = await api('GET', `/api/huespedes/${id}/reservas`);
    abrirModal(`Reservas del huésped ${id} (RF-14)`, tablaHTML(filas, [
      { titulo: 'Reserva', valor: f => f.id_reserva }, { titulo: 'Habitaciones', valor: f => esc(f.habitaciones) },
      { titulo: 'Entrada', valor: f => fecha(f.fecha_entrada) }, { titulo: 'Salida', valor: f => fecha(f.fecha_salida) },
      { titulo: 'Estado', valor: f => badge(f.estado) }, { titulo: 'Valor', valor: f => dinero(f.valor_alojamiento) }]));
  } catch (err) { alertaError(err); }
}
