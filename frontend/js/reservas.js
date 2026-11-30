// Reservas, nueva reserva (RF-07), estadias, consumos, pagos, check-out y facturas.

// ---------- Listado principal (GET /api/reservas usa la vista vw_reservas_detalle) ----------
async function cargarReservas() {
  const estado = document.getElementById('filtro-estado').value;
  const filas = await api('GET', '/api/reservas' + (estado ? `?estado=${encodeURIComponent(estado)}` : ''));
  document.getElementById('tabla-reservas').innerHTML = tablaHTML(filas, [
    { titulo: 'ID', valor: f => f.id_reserva },
    { titulo: 'Huésped', valor: f => esc(f.huesped) },
    { titulo: 'Habitaciones', valor: f => esc(f.habitaciones) },
    { titulo: 'Entrada', valor: f => fecha(f.fecha_entrada) },
    { titulo: 'Salida', valor: f => fecha(f.fecha_salida) },
    { titulo: 'Personas', valor: f => f.cantidad_personas },
    { titulo: 'Estado', valor: f => badge(f.estado) },
    { titulo: 'Total', valor: f => dinero(f.valor_alojamiento) },
    { titulo: 'Acciones', valor: accionesReserva },
  ]);
}
document.getElementById('filtro-estado').addEventListener('change', () => cargarReservas().catch(alertaError));

// Solo se muestran las acciones validas para el estado y el rol
function accionesReserva(f) {
  const b = [];
  b.push(`<button class="btn btn-sm btn-outline-secondary" onclick="verReserva(${f.id_reserva})">Detalle</button>`);
  b.push(`<button class="btn btn-sm btn-outline-secondary" onclick="verHistorial(${f.id_reserva})">Historial</button>`);
  if (puede('recepcionista') && f.estado === 'pendiente')
    b.push(`<button class="btn btn-sm btn-primary" onclick="accionReserva(${f.id_reserva}, 'confirmar')">Confirmar</button>`);
  if (puede('recepcionista', 'huesped') && ['pendiente', 'confirmada'].includes(f.estado))
    b.push(`<button class="btn btn-sm btn-outline-danger" onclick="pedirCancelacion(${f.id_reserva})">Cancelar</button>`);
  if (puede('recepcionista') && f.estado === 'confirmada')
    b.push(`<button class="btn btn-sm btn-success" onclick="accionReserva(${f.id_reserva}, 'checkin')">Check-in</button>`);
  if (puede('recepcionista') && f.estado === 'en curso')
    b.push(`<a class="btn btn-sm btn-outline-success" href="#estadias">Check-out</a>`);
  return `<div class="acciones">${b.join('')}</div>`;
}

async function accionReserva(id, accion) {
  try {
    await api('POST', `/api/reservas/${id}/${accion}`);
    alerta(accion === 'confirmar' ? `Reserva ${id} confirmada` : `Check-in de la reserva ${id} registrado`);
    cargarReservas();
  } catch (err) { alertaError(err); }
}

function pedirCancelacion(id) {
  abrirModal(`Cancelar reserva ${id}`, `<form id="form-cancelar">
      <label class="form-label">Motivo de la cancelación</label>
      <textarea class="form-control" name="motivo" required minlength="3"></textarea>
      <button class="btn btn-danger mt-3">Cancelar reserva</button></form>`);
  document.getElementById('form-cancelar').addEventListener('submit', async (e) => {
    e.preventDefault();
    try {
      await api('POST', `/api/reservas/${id}/cancelar`, datosFormulario(e.target));
      modal().hide();
      alerta(`Reserva ${id} cancelada`);
      cargarReservas();
    } catch (err) { alertaError(err); }
  });
}

async function verReserva(id) {
  try {
    const r = await api('GET', `/api/reservas/${id}`);
    abrirModal(`Reserva ${id}`, `<dl class="row mb-0">
      <dt class="col-sm-4">Huésped</dt><dd class="col-sm-8">${esc(r.huesped)}</dd>
      <dt class="col-sm-4">Habitaciones</dt><dd class="col-sm-8">${esc(r.habitaciones)}</dd>
      <dt class="col-sm-4">Fechas</dt><dd class="col-sm-8">${fecha(r.fecha_entrada)} a ${fecha(r.fecha_salida)} (${r.noches} noches)</dd>
      <dt class="col-sm-4">Personas</dt><dd class="col-sm-8">${r.cantidad_personas}</dd>
      <dt class="col-sm-4">Estado</dt><dd class="col-sm-8">${badge(r.estado)}</dd>
      <dt class="col-sm-4">Valor alojamiento</dt><dd class="col-sm-8">${dinero(r.valor_alojamiento)}</dd>
      <dt class="col-sm-4">Creada</dt><dd class="col-sm-8">${fechaHora(r.fecha_creacion)}</dd>
      ${r.motivo_cancelacion ? `<dt class="col-sm-4">Motivo de cancelación</dt><dd class="col-sm-8">${esc(r.motivo_cancelacion)}</dd>` : ''}
    </dl>`);
  } catch (err) { alertaError(err); }
}

// Historial generado por el trigger AFTER trg_historial_reserva (RN-18)
async function verHistorial(id) {
  try {
    const filas = await api('GET', `/api/reservas/${id}/historial`);
    abrirModal(`Historial de estados de la reserva ${id}`, tablaHTML(filas, [
      { titulo: 'Fecha', valor: f => fechaHora(f.fecha) },
      { titulo: 'Anterior', valor: f => f.estado_anterior ? badge(f.estado_anterior) : '' },
      { titulo: 'Nuevo', valor: f => badge(f.estado_nuevo) },
      { titulo: 'Usuario', valor: f => esc(f.usuario_bd) }]) +
      '<p class="small text-secondary mb-0">Registros insertados por el trigger trg_historial_reserva.</p>');
  } catch (err) { alertaError(err); }
}

// ---------- Nueva reserva ----------
let DISPONIBLES = [];

async function prepararNuevaReserva() {
  const campo = document.getElementById('campo-huesped');
  if (puede('huesped')) { campo.classList.add('d-none'); return; }
  const huespedes = await api('GET', '/api/huespedes');
  document.getElementById('nr-huesped').innerHTML = huespedes.map(h =>
    `<option value="${h.id_huesped}">${esc(h.nombres)} ${esc(h.apellidos)} · ${esc(h.tipo_documento)} ${esc(h.numero_documento)}</option>`).join('');
}

document.getElementById('form-disponibilidad').addEventListener('submit', async (e) => {
  e.preventDefault();
  const q = new URLSearchParams({
    entrada: document.getElementById('nr-entrada').value,
    salida: document.getElementById('nr-salida').value,
    personas: document.getElementById('nr-personas').value,
  });
  try {
    DISPONIBLES = await api('GET', `/api/disponibilidad?${q}`);
    document.getElementById('bloque-disponibles').classList.remove('d-none');
    document.getElementById('tabla-disponibles').innerHTML = tablaHTML(DISPONIBLES, [
      { titulo: '', valor: f => `<input class="form-check-input sel-hab" type="checkbox" value="${f.id_habitacion}">` },
      { titulo: 'Número', valor: f => esc(f.numero) }, { titulo: 'Piso', valor: f => f.piso },
      { titulo: 'Tipo', valor: f => esc(f.tipo) }, { titulo: 'Capacidad', valor: f => f.capacidad },
      { titulo: 'Tarifa', valor: f => dinero(f.tarifa) }, { titulo: 'Noches', valor: f => f.noches },
      { titulo: 'Valor', valor: f => dinero(f.valor_estadia) },
      { titulo: 'Alcanza sola', valor: f => f.cubre_sola ? 'Sí' : 'No' }]);
    document.querySelectorAll('.sel-hab').forEach(c => c.addEventListener('change', recalcular));
    recalcular();
  } catch (err) { alertaError(err); }
});

function seleccionadas() { return [...document.querySelectorAll('.sel-hab:checked')].map(c => Number(c.value)); }

// Estimado en el navegador; el valor definitivo lo calcula pr_crear_reserva
function recalcular() {
  const ids = seleccionadas();
  const elegidas = DISPONIBLES.filter(d => ids.includes(d.id_habitacion));
  document.getElementById('nr-capacidad').textContent = elegidas.reduce((s, d) => s + d.capacidad, 0);
  document.getElementById('nr-total').textContent = dinero(elegidas.reduce((s, d) => s + Number(d.valor_estadia), 0));
}

document.getElementById('btn-crear-reserva').addEventListener('click', async () => {
  const cuerpo = {
    fecha_entrada: document.getElementById('nr-entrada').value,
    fecha_salida: document.getElementById('nr-salida').value,
    cantidad_personas: Number(document.getElementById('nr-personas').value),
    habitaciones: seleccionadas(),
  };
  if (!puede('huesped')) cuerpo.id_huesped = Number(document.getElementById('nr-huesped').value);
  try {
    const r = await api('POST', '/api/reservas', cuerpo);
    alerta(`Reserva ${r.id_reserva} creada (${r.habitaciones}) por ${dinero(r.valor_alojamiento)}. Estado: ${r.estado}`);
    document.getElementById('bloque-disponibles').classList.add('d-none');
    location.hash = '#reservas';
  } catch (err) { alertaError(err); }
});

// ---------- Estadias ----------
async function cargarEstadias() {
  const filas = await api('GET', '/api/estadias');
  document.getElementById('tabla-estadias').innerHTML = tablaHTML(filas, [
    { titulo: 'Estadía', valor: f => f.id_estadia }, { titulo: 'Reserva', valor: f => f.id_reserva },
    { titulo: 'Huésped', valor: f => esc(f.huesped) }, { titulo: 'Habitaciones', valor: f => esc(f.habitaciones) },
    { titulo: 'Check-in', valor: f => fechaHora(f.fecha_checkin) }, { titulo: 'Check-out', valor: f => fechaHora(f.fecha_checkout) },
    { titulo: 'Estado', valor: f => badge(f.estado_estadia) },
    { titulo: 'Alojamiento', valor: f => dinero(f.valor_alojamiento) }, { titulo: 'Consumos', valor: f => dinero(f.total_consumos) },
    { titulo: 'Pagado', valor: f => dinero(f.total_pagado) },
    { titulo: 'Acciones', valor: f => `<div class="acciones">
        <button class="btn btn-sm btn-outline-secondary" onclick="verConsumos(${f.id_estadia})">Consumos</button>
        ${puede('recepcionista') && !f.fecha_checkout ? `<button class="btn btn-sm btn-outline-primary" onclick="formConsumo(${f.id_estadia})">+ Consumo</button>
          <button class="btn btn-sm btn-outline-primary" onclick="formPago(${f.id_reserva})">+ Pago</button>` : ''}
        ${puede('recepcionista') && !f.fecha_checkout ? `<button class="btn btn-sm btn-success" onclick="hacerCheckout(${f.id_estadia})">Check-out</button>` : ''}
        ${f.id_factura ? `<button class="btn btn-sm btn-outline-dark" onclick="verFactura(${f.id_estadia})">Factura</button>` : ''}
      </div>` },
  ]);
}

async function verConsumos(id) {
  try {
    const filas = await api('GET', `/api/estadias/${id}/consumos`);
    abrirModal(`Consumos de la estadía ${id}`, tablaHTML(filas, [
      { titulo: 'Fecha', valor: f => fechaHora(f.fecha) }, { titulo: 'Servicio', valor: f => esc(f.servicio) },
      { titulo: 'Cantidad', valor: f => f.cantidad }, { titulo: 'Precio unitario', valor: f => dinero(f.precio_unitario) },
      { titulo: 'Subtotal', valor: f => dinero(f.subtotal) }]));
  } catch (err) { alertaError(err); }
}

async function formConsumo(id) {
  const servicios = await api('GET', '/api/servicios').catch(alertaError);
  abrirModal(`Registrar consumo en la estadía ${id}`, `<form id="form-consumo" class="row g-2">
    <div class="col-8"><label class="form-label">Servicio</label><select class="form-select" name="id_servicio">
      ${servicios.map(s => `<option value="${s.id_servicio}">${esc(s.nombre)} · ${dinero(s.precio)}</option>`).join('')}</select></div>
    <div class="col-4"><label class="form-label">Cantidad</label><input class="form-control" type="number" min="1" value="1" name="cantidad"></div>
    <div class="col-12 small text-secondary">El precio lo toma PostgreSQL del catálogo (trigger trg_validar_consumo).</div>
    <div class="col-12"><button class="btn btn-primary">Registrar</button></div></form>`);
  document.getElementById('form-consumo').addEventListener('submit', async (e) => {
    e.preventDefault();
    const d = datosFormulario(e.target);
    try {
      await api('POST', `/api/estadias/${id}/consumos`, { id_servicio: Number(d.id_servicio), cantidad: Number(d.cantidad) });
      modal().hide(); alerta('Consumo registrado'); cargarEstadias();
    } catch (err) { alertaError(err); }
  });
}

function formPago(idReserva) {
  abrirModal(`Registrar pago de la reserva ${idReserva}`, `<form id="form-pago" class="row g-2">
    <div class="col-md-4"><label class="form-label">Valor</label><input class="form-control" type="number" step="any" name="valor" required></div>
    <div class="col-md-4"><label class="form-label">Medio</label><select class="form-select" name="medio"><option>efectivo</option><option>tarjeta</option><option>transferencia</option></select></div>
    <div class="col-md-4"><label class="form-label">Concepto</label><select class="form-select" name="concepto"><option>anticipo</option><option selected>final</option></select></div>
    <div class="col-12"><button class="btn btn-primary">Registrar pago</button></div></form>`);
  document.getElementById('form-pago').addEventListener('submit', async (e) => {
    e.preventDefault();
    const d = datosFormulario(e.target);
    try {
      await api('POST', '/api/pagos', { id_reserva: idReserva, valor: Number(d.valor), medio: d.medio, concepto: d.concepto });
      modal().hide(); alerta('Pago registrado'); cargarEstadias();
    } catch (err) { alertaError(err); }
  });
}

async function hacerCheckout(id) {
  try {
    const f = await api('POST', `/api/estadias/${id}/checkout`);
    alerta(`Check-out realizado. Factura ${f.id_factura}: total ${dinero(f.total)}, saldo ${dinero(f.saldo)}`);
    cargarEstadias();
  } catch (err) { alertaError(err); }
}

async function verFactura(id) {
  try {
    const f = await api('GET', `/api/estadias/${id}/factura`);
    abrirModal(`Factura ${f.id_factura}`, `<dl class="row mb-0">
      <dt class="col-sm-5">Huésped</dt><dd class="col-sm-7">${esc(f.huesped)}</dd>
      <dt class="col-sm-5">Reserva / habitaciones</dt><dd class="col-sm-7">${f.id_reserva} · ${esc(f.habitaciones)}</dd>
      <dt class="col-sm-5">Emitida</dt><dd class="col-sm-7">${fechaHora(f.fecha_emision)}</dd>
      <dt class="col-sm-5">Noches</dt><dd class="col-sm-7">${dinero(f.subtotal_noches)}</dd>
      <dt class="col-sm-5">Consumos</dt><dd class="col-sm-7">${dinero(f.subtotal_consumos)}</dd>
      <dt class="col-sm-5">Total</dt><dd class="col-sm-7 fw-semibold">${dinero(f.total)}</dd>
      <dt class="col-sm-5">Pagos aplicados</dt><dd class="col-sm-7">${dinero(f.pagos_aplicados)}</dd>
      <dt class="col-sm-5">Saldo</dt><dd class="col-sm-7">${dinero(f.saldo)}</dd></dl>`);
  } catch (err) { alertaError(err); }
}
