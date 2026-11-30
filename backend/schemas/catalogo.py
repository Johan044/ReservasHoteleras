"""Modelos Pydantic de las cinco entidades con CRUD.

Modelo *Crear*: todos los campos obligatorios (POST).
Modelo *Actualizar*: todos opcionales; el PUT solo cambia los que se envian.
Las reglas que dependen de otras filas (cruces, facturas) las valida PostgreSQL.
"""
from decimal import Decimal
from typing import Literal, Optional

from pydantic import BaseModel, ConfigDict, Field

Dinero = Field(gt=0, max_digits=14, decimal_places=2)


class Base(BaseModel):
    model_config = ConfigDict(extra="forbid", str_strip_whitespace=True)


# ---------- Huespedes (RF-01) ----------
class HuespedCrear(Base):
    tipo_documento: Literal["CC", "CE", "PA", "TI"]
    numero_documento: str = Field(min_length=3, max_length=25)
    nombres: str = Field(min_length=1, max_length=100)
    apellidos: str = Field(min_length=1, max_length=100)
    telefono: Optional[str] = Field(default=None, max_length=25)
    correo: str = Field(max_length=150, pattern=r"^[^@\s]+@[^@\s]+\.[^@\s]+$")
    pais_origen: str = Field(default="Colombia", min_length=2, max_length=70)


class HuespedActualizar(Base):
    tipo_documento: Optional[Literal["CC", "CE", "PA", "TI"]] = None
    numero_documento: Optional[str] = Field(default=None, min_length=3, max_length=25)
    nombres: Optional[str] = Field(default=None, min_length=1, max_length=100)
    apellidos: Optional[str] = Field(default=None, min_length=1, max_length=100)
    telefono: Optional[str] = Field(default=None, max_length=25)
    correo: Optional[str] = Field(default=None, max_length=150, pattern=r"^[^@\s]+@[^@\s]+\.[^@\s]+$")
    pais_origen: Optional[str] = Field(default=None, min_length=2, max_length=70)


# ---------- Tipos de habitacion (RF-02, RF-04) ----------
class TipoCrear(Base):
    nombre: str = Field(min_length=2, max_length=30)
    capacidad_maxima: int = Field(ge=1, le=6, description="RN-06: entre 1 y 6 (lo valida tambien un CHECK)")
    tarifa_noche: Decimal = Field(description="RN-05: mayor que cero", max_digits=12, decimal_places=2)


class TipoActualizar(Base):
    nombre: Optional[str] = Field(default=None, min_length=2, max_length=30)
    capacidad_maxima: Optional[int] = None
    tarifa_noche: Optional[Decimal] = Field(default=None, max_digits=12, decimal_places=2)


# ---------- Habitaciones (RF-03, RF-05) ----------
class HabitacionCrear(Base):
    numero: str = Field(min_length=1, max_length=10)
    piso: int = Field(ge=1, le=20)
    id_tipo: int
    estado: Literal["disponible", "mantenimiento"] = "disponible"


class HabitacionActualizar(Base):
    numero: Optional[str] = Field(default=None, min_length=1, max_length=10)
    piso: Optional[int] = Field(default=None, ge=1, le=20)
    id_tipo: Optional[int] = None
    # RF-05: el administrador solo alterna disponible/mantenimiento; "ocupada" lo ponen check-in y check-out.
    estado: Optional[Literal["disponible", "mantenimiento"]] = None


# ---------- Servicios adicionales (RF-11) ----------
class ServicioCrear(Base):
    nombre: str = Field(min_length=2, max_length=80)
    categoria: str = Field(min_length=2, max_length=50)
    precio: Decimal = Field(max_digits=12, decimal_places=2, description="RN-14: mayor que cero")


class ServicioActualizar(Base):
    nombre: Optional[str] = Field(default=None, min_length=2, max_length=80)
    categoria: Optional[str] = Field(default=None, min_length=2, max_length=50)
    precio: Optional[Decimal] = Field(default=None, max_digits=12, decimal_places=2)


# ---------- Pagos (RF-09) ----------
class PagoCrear(Base):
    id_reserva: int
    valor: Decimal = Field(max_digits=14, decimal_places=2, description="RN-13: mayor que cero")
    medio: Literal["efectivo", "tarjeta", "transferencia"]
    concepto: Literal["anticipo", "final"] = "anticipo"


class PagoActualizar(Base):
    valor: Optional[Decimal] = Field(default=None, max_digits=14, decimal_places=2)
    medio: Optional[Literal["efectivo", "tarjeta", "transferencia"]] = None
    concepto: Optional[Literal["anticipo", "final"]] = None
