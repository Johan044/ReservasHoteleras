"""CRUD de Pago (GET, GET por ID, POST, PUT, DELETE) sobre la tabla pagos."""
from fastapi import APIRouter, Depends, Response, status

from backend.schemas.catalogo import PagoCrear, PagoActualizar
from backend.services import crud
from backend.services.auth import requiere

router = APIRouter(prefix="/api/pagos", tags=["Pagos"])
TABLA, PK, NOMBRE = "pagos", "id_pago", "Pago"
LECTURA = ("recepcionista", "gerente")
ESCRITURA = ("recepcionista",)


@router.get("", summary="Listar Pago")
def listar(u: dict = Depends(requiere(*LECTURA))):
    return crud.listar(u, TABLA, PK)


@router.get("/{id_}", summary="Consultar por ID")
def obtener(id_: int, u: dict = Depends(requiere(*LECTURA))):
    return crud.obtener(u, TABLA, PK, id_, NOMBRE)


@router.post("", status_code=status.HTTP_201_CREATED, summary="Crear")
def crear(datos: PagoCrear, u: dict = Depends(requiere(*ESCRITURA))):
    return crud.crear(u, TABLA, datos.model_dump())


@router.put("/{id_}", summary="Actualizar (solo los campos enviados)")
def actualizar(id_: int, datos: PagoActualizar, u: dict = Depends(requiere(*ESCRITURA))):
    return crud.actualizar(u, TABLA, PK, id_, datos.model_dump(exclude_unset=True), NOMBRE)


@router.delete("/{id_}", status_code=status.HTTP_204_NO_CONTENT, summary="Eliminar")
def eliminar(id_: int, u: dict = Depends(requiere(*ESCRITURA))):
    crud.eliminar(u, TABLA, PK, id_, NOMBRE)
    return Response(status_code=status.HTTP_204_NO_CONTENT)
