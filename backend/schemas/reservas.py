"""Modelos de reservas, estadias, consumos y autenticacion."""
from datetime import date
from typing import Literal, Optional

from pydantic import BaseModel, ConfigDict, Field, model_validator


class Base(BaseModel):
    model_config = ConfigDict(extra="forbid", str_strip_whitespace=True)


class ReservaCrear(Base):
    """Entrada de RF-07. El huesped autenticado no envia id_huesped: se usa el suyo."""
    id_huesped: Optional[int] = Field(default=None, description="Obligatorio para recepcion")
    fecha_entrada: date
    fecha_salida: date
    cantidad_personas: int = Field(ge=1, le=50)
    habitaciones: list[int] = Field(min_length=1, max_length=20, description="IDs de habitacion")

    @model_validator(mode="after")
    def validar_fechas(self):
        if self.fecha_salida <= self.fecha_entrada:
            raise ValueError("la fecha de salida debe ser posterior a la de entrada")
        return self


class Cancelacion(Base):
    motivo: str = Field(min_length=3, max_length=300)


class ConsumoCrear(Base):
    """El precio no se envia: lo toma el trigger trg_validar_consumo del catalogo."""
    id_servicio: int
    cantidad: int = Field(ge=1, le=100)


class Login(Base):
    usuario: str = Field(min_length=3, max_length=40)
    contrasena: str = Field(min_length=6, max_length=100)


class Registro(Base):
    usuario: str = Field(min_length=3, max_length=40, pattern=r"^[a-zA-Z0-9_.]+$")
    contrasena: str = Field(min_length=8, max_length=100)
    tipo_documento: Literal["CC", "CE", "PA", "TI"]
    numero_documento: str = Field(min_length=3, max_length=25)
    nombres: str = Field(min_length=1, max_length=100)
    apellidos: str = Field(min_length=1, max_length=100)
    telefono: Optional[str] = Field(default=None, max_length=25)
    correo: str = Field(max_length=150, pattern=r"^[^@\s]+@[^@\s]+\.[^@\s]+$")
    pais_origen: str = Field(default="Colombia", max_length=70)
