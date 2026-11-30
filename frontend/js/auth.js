// Inicio de sesion y registro (login.html) y cierre de sesion (index.html)

const formLogin = document.getElementById('form-login');
if (formLogin) {
  formLogin.addEventListener('submit', async (e) => {
    e.preventDefault();
    try {
      await api('POST', '/api/auth/login', datosFormulario(formLogin));
      location.href = '/';
    } catch (err) { alertaError(err); }
  });
}

const formRegistro = document.getElementById('form-registro');
if (formRegistro) {
  formRegistro.addEventListener('submit', async (e) => {
    e.preventDefault();
    const datos = datosFormulario(formRegistro);
    if (!datos.telefono) delete datos.telefono;
    try {
      await api('POST', '/api/auth/registro', datos);
      location.href = '/';
    } catch (err) { alertaError(err); }
  });
}

async function cerrarSesion() {
  await api('POST', '/api/auth/logout');
  location.href = '/login';
}
