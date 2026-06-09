export type UserRole = 'productor' | 'comprador' | 'admin'

export interface Profile {
  id: string
  nombre: string
  apellidos: string
  telefono: string
  direccion: string
  dni: string
  role: UserRole
  avatar_url: string
  created_at: string
  updated_at: string
}

export interface Biohuerto {
  id: string
  user_id: string
  nombre: string
  codigo: string
  ubicacion: string
  latitud: number | null
  longitud: number | null
  area: number | null
  descripcion: string
  activo: boolean
  created_at: string
  updated_at: string
}

export type EtapaCultivo = 'germinacion' | 'crecimiento' | 'floracion' | 'fructificacion' | 'cosecha' | 'finalizado'

export interface Cultivo {
  id: string
  biohuerto_id: string
  user_id: string
  especie: string
  variedad: string
  fecha_siembra: string
  fecha_cosecha_estimada: string | null
  fecha_cosecha_real: string | null
  etapa: EtapaCultivo
  cantidad: number | null
  unidad_cantidad: string
  area_sembrada: number | null
  temporada: string
  notas: string
  activo: boolean
  created_at: string
  updated_at: string
  biohuertos?: Biohuerto
}

export interface MonitoreoRegistro {
  id: string
  biohuerto_id: string
  cultivo_id: string | null
  user_id: string
  fecha_registro: string
  humedad: number | null
  temperatura: number | null
  luminosidad: number | null
  ph_suelo: number | null
  nivel_agua: number | null
  incidencias: string
  notas: string
  created_at: string
  biohuertos?: Biohuerto
  cultivos?: Cultivo
}

export type TipoAlerta = 'riego' | 'fertilizacion' | 'control_preventivo' | 'cosecha' | 'rotacion' | 'otro'
export type PrioridadAlerta = 'baja' | 'media' | 'alta'

export interface Alerta {
  id: string
  biohuerto_id: string
  cultivo_id: string | null
  user_id: string
  tipo: TipoAlerta
  titulo: string
  descripcion: string
  fecha_programada: string
  fecha_completada: string | null
  prioridad: PrioridadAlerta
  completada: boolean
  created_at: string
  biohuertos?: Biohuerto
  cultivos?: Cultivo
}

export interface Diagnostico {
  id: string
  biohuerto_id: string | null
  cultivo_id: string | null
  user_id: string
  tipo_diagnostico: 'formulario' | 'imagen'
  sintomas: string
  imagen_url: string
  cultivo_afectado: string
  parte_afectada: string
  resultado_ia: string
  recomendaciones: string
  fecha: string
  created_at: string
}

export interface CosechaPublicada {
  id: string
  biohuerto_id: string | null
  cultivo_id: string | null
  user_id: string
  producto: string
  descripcion: string
  cantidad: number
  unidad: string
  precio_referencial: number | null
  fecha_cosecha: string
  foto_url: string
  contacto: string
  disponible: boolean
  created_at: string
  updated_at: string
  profiles?: Profile
  biohuertos?: Biohuerto
}

export type TipoPractica = 'compost' | 'sin_agroquimicos' | 'riego_eficiente' | 'control_biologico' | 'rotacion' | 'compostaje' | 'lombricomposta' | 'otro'

export interface Trazabilidad {
  id: string
  cultivo_id: string
  user_id: string
  tipo_practica: TipoPractica
  descripcion: string
  fecha_aplicacion: string
  certificable: boolean
  created_at: string
  cultivos?: Cultivo
}

export type TipoCosto = 'insumo' | 'agua' | 'mano_obra' | 'herramientas' | 'otro'

export interface CostoProduccion {
  id: string
  cultivo_id: string
  user_id: string
  tipo: TipoCosto
  descripcion: string
  cantidad: number
  unidad: string
  costo_unitario: number
  costo_total: number
  fecha: string
  created_at: string
  cultivos?: Cultivo
}
