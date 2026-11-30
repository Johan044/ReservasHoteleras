"""CRUD de Servicio adicional (GET, GET por ID, POST, PUT, DELETE) sobre la tabla servicios_adicionales."""
from fastapi import APIRouter, Depends, Response, status

from backend.schemas.catalogo import ServicioCrear, ServicioActualizar
from backend.services import crud
from backend.services.auth import requiere, TODOS

router = APIRouter(prefix="/api/servicios", tags=["Servicios adicionales"])
TABLA, PK, NOMBRE = "servicios_adicionales", "id_servicio", "Servicio adicional"
LECTURA = TODOS
ESCRITURA = ("administrador",)


@router.get("", summary="Listar Servicio adicional")
def listar(u: dict = Depends(requiere(*LECTURA))):
    return crud.listar(u, TABLA, PK)


@router.get("/{id_}", summary="Consultar por ID")
def obtener(id_: int, u: dict = Depends(requiere(*LECTURA))):
    return crud.obtener(u, TABLA, PK, id_, NOMBRE)


@router.post("", status_code=status.HTTP_201_CREATED, summary="Crear")
def crear(datos: ServicioCrear, u: dict = Depends(requiere(*ESCRITURA))):
    return crud.crear(u, TABLA, datos.model_dump())


@router.put("/{id_}", summary="Actualizar (solo los campos enviados)")
def actualizar(id_: int, datos: ServicioActualizar, u: dict = Depends(requiere(*ESCRITURA))):
    return crud.actualizar(u, TABLA, PK, id_, datos.model_dump(exclude_unset=True), NOMBRE)


@router.delete("/{id_}", status_code=status.HTTP_204_NO_CONTENT, summary="Eliminar")
def eliminar(id_: int, u: dict = Depends(requiere(*ESCRITURA))):
    crud.eliminar(u, TABLA, PK, id_, NOMBRE)
    return Response(status_code=status.HTTP_204_NO_CONTENT)
