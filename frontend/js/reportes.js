// Reportes de gerencia (RF-15, RF-16) y preguntas de negocio P1 a P10 (R5)

const REPORTES = [
  { id: 'ocupacion', nombre: 'Ocupación por mes y tipo (RF-15)', url: () => `/api/reportes/ocupacion?anio=${document.getElementById('rep-anio').value}`, anio: true,
    desc: 'fn_reporte_ocupacion: noches de reservas no canceladas / (habitaciones del tipo x días del mes).' },
  { id: 'ingresos', nombre: 'Ingresos por tipo de habitación (RF-16)', url: () => '/api/reportes/ingresos',
    desc: 'Vista vw_ingresos_tipo: tarifa aplicada x noches de reservas con factura.' },
  { id: 'cancelaciones', nombre: 'Tasa de cancelación por tipo (RF-16)', url: () => '/api/reportes/cancelaciones',
    desc: 'Vista vw_p05_cancelacion_por_tipo: reservas canceladas / reservas del tipo (COUNT DISTINCT).' },
];

async function prepararReportes() {
  const sel = document.getElementById('rep-tipo');
  if (!sel.options.length) {
    const preguntas = await api('GET', '/api/reportes/preguntas');
    preguntas.forEach(p => REPORTES.push({ id: 'p' + p.numero, nombre: `P${p.numero}. ${p.pregunta}`,
      url: () => `/api/reportes/preguntas/${p.numero}`, desc: '' }));
    sel.innerHTML = REPORTES.map(r => `<option value="${r.id}">${esc(r.nombre)}</option>`).join('');
    document.getElementById('rep-anio').value = new Date().getFullYear();
    sel.addEventListener('change', verReporte);
    document.getElementById('rep-ver').addEventListener('click', verReporte);
    document.getElementById('rep-filtro').addEventListener('input', filtrarReporte);
  }
  await verReporte();
}

async function verReporte() {
  const r = REPORTES.find(x => x.id === document.getElementById('rep-tipo').value);
  document.getElementById('rep-anio-campo').classList.toggle('d-none', !r.anio);
  try {
    let datos = await api('GET', r.url());
    let desc = r.desc;
    if (datos && datos.filas) { desc = `Vista ${datos.vista} (05_consultas_negocio.sql).`; datos = datos.filas; }
    document.getElementById('rep-descripcion').textContent = desc;
    document.getElementById('rep-resultado').innerHTML = tablaAuto(datos);
    filtrarReporte();
  } catch (err) { alertaError(err); }
}

function filtrarReporte() {
  const texto = document.getElementById('rep-filtro').value.toLowerCase();
  document.querySelectorAll('#rep-resultado tbody tr').forEach(tr =>
    tr.classList.toggle('d-none', !tr.textContent.toLowerCase().includes(texto)));
}
