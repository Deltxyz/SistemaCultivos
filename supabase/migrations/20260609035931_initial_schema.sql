/*
# BioHuertos Urbanos - Esquema inicial completo

## Tablas: profiles, biohuertos, cultivos, monitoreo_registros, alertas,
##         diagnosticos, cosechas_publicadas, trazabilidad, costos_produccion

## Roles: productor, comprador, admin
## RLS habilitado en todas las tablas
## Trigger para crear perfil automáticamente al registrarse
*/

-- ============================================================
-- TABLE: profiles (primero, para que las funciones puedan referenciarla)
-- ============================================================
CREATE TABLE IF NOT EXISTS profiles (
  id uuid PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  nombre text NOT NULL DEFAULT '',
  apellidos text NOT NULL DEFAULT '',
  telefono text DEFAULT '',
  direccion text DEFAULT '',
  dni text DEFAULT '',
  role text NOT NULL DEFAULT 'comprador' CHECK (role IN ('productor', 'comprador', 'admin')),
  avatar_url text DEFAULT '',
  created_at timestamptz DEFAULT now(),
  updated_at timestamptz DEFAULT now()
);

ALTER TABLE profiles ENABLE ROW LEVEL SECURITY;

-- ============================================================
-- FUNCIONES AUXILIARES (después de crear profiles)
-- ============================================================
CREATE OR REPLACE FUNCTION get_user_role()
RETURNS TEXT AS $$
  SELECT role FROM public.profiles WHERE id = auth.uid();
$$ LANGUAGE sql SECURITY DEFINER STABLE;

CREATE OR REPLACE FUNCTION is_admin()
RETURNS BOOLEAN AS $$
  SELECT EXISTS (SELECT 1 FROM public.profiles WHERE id = auth.uid() AND role = 'admin');
$$ LANGUAGE sql SECURITY DEFINER STABLE;

-- ============================================================
-- POLÍTICAS: profiles
-- ============================================================
DROP POLICY IF EXISTS "profiles_select_auth" ON profiles;
CREATE POLICY "profiles_select_auth" ON profiles FOR SELECT
  TO authenticated USING (true);

DROP POLICY IF EXISTS "profiles_insert_own" ON profiles;
CREATE POLICY "profiles_insert_own" ON profiles FOR INSERT
  TO authenticated WITH CHECK (auth.uid() = id);

DROP POLICY IF EXISTS "profiles_update_own" ON profiles;
CREATE POLICY "profiles_update_own" ON profiles FOR UPDATE
  TO authenticated USING (auth.uid() = id OR is_admin()) WITH CHECK (auth.uid() = id OR is_admin());

DROP POLICY IF EXISTS "profiles_delete_admin" ON profiles;
CREATE POLICY "profiles_delete_admin" ON profiles FOR DELETE
  TO authenticated USING (is_admin());

-- ============================================================
-- TABLE: biohuertos
-- ============================================================
CREATE TABLE IF NOT EXISTS biohuertos (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL DEFAULT auth.uid() REFERENCES auth.users(id) ON DELETE CASCADE,
  nombre text NOT NULL,
  codigo text DEFAULT '',
  ubicacion text DEFAULT '',
  latitud numeric(10,7),
  longitud numeric(10,7),
  area numeric(10,2),
  descripcion text DEFAULT '',
  activo boolean NOT NULL DEFAULT true,
  created_at timestamptz DEFAULT now(),
  updated_at timestamptz DEFAULT now()
);

ALTER TABLE biohuertos ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "biohuertos_select_auth" ON biohuertos;
CREATE POLICY "biohuertos_select_auth" ON biohuertos FOR SELECT
  TO authenticated USING (user_id = auth.uid() OR is_admin());

DROP POLICY IF EXISTS "biohuertos_insert_own" ON biohuertos;
CREATE POLICY "biohuertos_insert_own" ON biohuertos FOR INSERT
  TO authenticated WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "biohuertos_update_own" ON biohuertos;
CREATE POLICY "biohuertos_update_own" ON biohuertos FOR UPDATE
  TO authenticated USING (user_id = auth.uid() OR is_admin()) WITH CHECK (user_id = auth.uid() OR is_admin());

DROP POLICY IF EXISTS "biohuertos_delete_own" ON biohuertos;
CREATE POLICY "biohuertos_delete_own" ON biohuertos FOR DELETE
  TO authenticated USING (user_id = auth.uid() OR is_admin());

-- ============================================================
-- TABLE: cultivos
-- ============================================================
CREATE TABLE IF NOT EXISTS cultivos (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  biohuerto_id uuid NOT NULL REFERENCES biohuertos(id) ON DELETE CASCADE,
  user_id uuid NOT NULL DEFAULT auth.uid() REFERENCES auth.users(id) ON DELETE CASCADE,
  especie text NOT NULL,
  variedad text DEFAULT '',
  fecha_siembra date NOT NULL,
  fecha_cosecha_estimada date,
  fecha_cosecha_real date,
  etapa text NOT NULL DEFAULT 'germinacion' CHECK (etapa IN ('germinacion','crecimiento','floracion','fructificacion','cosecha','finalizado')),
  cantidad numeric(10,2),
  unidad_cantidad text DEFAULT 'kg',
  area_sembrada numeric(10,2),
  temporada text DEFAULT '',
  notas text DEFAULT '',
  activo boolean NOT NULL DEFAULT true,
  created_at timestamptz DEFAULT now(),
  updated_at timestamptz DEFAULT now()
);

ALTER TABLE cultivos ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "cultivos_select_own" ON cultivos;
CREATE POLICY "cultivos_select_own" ON cultivos FOR SELECT
  TO authenticated USING (user_id = auth.uid() OR is_admin());

DROP POLICY IF EXISTS "cultivos_insert_own" ON cultivos;
CREATE POLICY "cultivos_insert_own" ON cultivos FOR INSERT
  TO authenticated WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "cultivos_update_own" ON cultivos;
CREATE POLICY "cultivos_update_own" ON cultivos FOR UPDATE
  TO authenticated USING (user_id = auth.uid() OR is_admin()) WITH CHECK (user_id = auth.uid() OR is_admin());

DROP POLICY IF EXISTS "cultivos_delete_own" ON cultivos;
CREATE POLICY "cultivos_delete_own" ON cultivos FOR DELETE
  TO authenticated USING (user_id = auth.uid() OR is_admin());

-- ============================================================
-- TABLE: monitoreo_registros
-- ============================================================
CREATE TABLE IF NOT EXISTS monitoreo_registros (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  biohuerto_id uuid NOT NULL REFERENCES biohuertos(id) ON DELETE CASCADE,
  cultivo_id uuid REFERENCES cultivos(id) ON DELETE SET NULL,
  user_id uuid NOT NULL DEFAULT auth.uid() REFERENCES auth.users(id) ON DELETE CASCADE,
  fecha_registro timestamptz NOT NULL DEFAULT now(),
  humedad numeric(5,2),
  temperatura numeric(5,2),
  luminosidad numeric(8,2),
  ph_suelo numeric(4,2),
  nivel_agua numeric(5,2),
  incidencias text DEFAULT '',
  notas text DEFAULT '',
  created_at timestamptz DEFAULT now()
);

ALTER TABLE monitoreo_registros ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "monitoreo_select_own" ON monitoreo_registros;
CREATE POLICY "monitoreo_select_own" ON monitoreo_registros FOR SELECT
  TO authenticated USING (user_id = auth.uid() OR is_admin());

DROP POLICY IF EXISTS "monitoreo_insert_own" ON monitoreo_registros;
CREATE POLICY "monitoreo_insert_own" ON monitoreo_registros FOR INSERT
  TO authenticated WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "monitoreo_update_own" ON monitoreo_registros;
CREATE POLICY "monitoreo_update_own" ON monitoreo_registros FOR UPDATE
  TO authenticated USING (user_id = auth.uid() OR is_admin()) WITH CHECK (user_id = auth.uid() OR is_admin());

DROP POLICY IF EXISTS "monitoreo_delete_own" ON monitoreo_registros;
CREATE POLICY "monitoreo_delete_own" ON monitoreo_registros FOR DELETE
  TO authenticated USING (user_id = auth.uid() OR is_admin());

-- ============================================================
-- TABLE: alertas
-- ============================================================
CREATE TABLE IF NOT EXISTS alertas (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  biohuerto_id uuid NOT NULL REFERENCES biohuertos(id) ON DELETE CASCADE,
  cultivo_id uuid REFERENCES cultivos(id) ON DELETE SET NULL,
  user_id uuid NOT NULL DEFAULT auth.uid() REFERENCES auth.users(id) ON DELETE CASCADE,
  tipo text NOT NULL DEFAULT 'otro' CHECK (tipo IN ('riego','fertilizacion','control_preventivo','cosecha','rotacion','otro')),
  titulo text NOT NULL,
  descripcion text DEFAULT '',
  fecha_programada timestamptz NOT NULL,
  fecha_completada timestamptz,
  prioridad text NOT NULL DEFAULT 'media' CHECK (prioridad IN ('baja','media','alta')),
  completada boolean NOT NULL DEFAULT false,
  created_at timestamptz DEFAULT now()
);

ALTER TABLE alertas ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "alertas_select_own" ON alertas;
CREATE POLICY "alertas_select_own" ON alertas FOR SELECT
  TO authenticated USING (user_id = auth.uid() OR is_admin());

DROP POLICY IF EXISTS "alertas_insert_own" ON alertas;
CREATE POLICY "alertas_insert_own" ON alertas FOR INSERT
  TO authenticated WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "alertas_update_own" ON alertas;
CREATE POLICY "alertas_update_own" ON alertas FOR UPDATE
  TO authenticated USING (user_id = auth.uid() OR is_admin()) WITH CHECK (user_id = auth.uid() OR is_admin());

DROP POLICY IF EXISTS "alertas_delete_own" ON alertas;
CREATE POLICY "alertas_delete_own" ON alertas FOR DELETE
  TO authenticated USING (user_id = auth.uid() OR is_admin());

-- ============================================================
-- TABLE: diagnosticos
-- ============================================================
CREATE TABLE IF NOT EXISTS diagnosticos (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  biohuerto_id uuid REFERENCES biohuertos(id) ON DELETE SET NULL,
  cultivo_id uuid REFERENCES cultivos(id) ON DELETE SET NULL,
  user_id uuid NOT NULL DEFAULT auth.uid() REFERENCES auth.users(id) ON DELETE CASCADE,
  tipo_diagnostico text NOT NULL DEFAULT 'formulario' CHECK (tipo_diagnostico IN ('formulario','imagen')),
  sintomas text DEFAULT '',
  imagen_url text DEFAULT '',
  cultivo_afectado text DEFAULT '',
  parte_afectada text DEFAULT '',
  resultado_ia text DEFAULT '',
  recomendaciones text DEFAULT '',
  fecha timestamptz NOT NULL DEFAULT now(),
  created_at timestamptz DEFAULT now()
);

ALTER TABLE diagnosticos ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "diagnosticos_select_own" ON diagnosticos;
CREATE POLICY "diagnosticos_select_own" ON diagnosticos FOR SELECT
  TO authenticated USING (user_id = auth.uid() OR is_admin());

DROP POLICY IF EXISTS "diagnosticos_insert_own" ON diagnosticos;
CREATE POLICY "diagnosticos_insert_own" ON diagnosticos FOR INSERT
  TO authenticated WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "diagnosticos_update_own" ON diagnosticos;
CREATE POLICY "diagnosticos_update_own" ON diagnosticos FOR UPDATE
  TO authenticated USING (user_id = auth.uid() OR is_admin()) WITH CHECK (user_id = auth.uid() OR is_admin());

DROP POLICY IF EXISTS "diagnosticos_delete_own" ON diagnosticos;
CREATE POLICY "diagnosticos_delete_own" ON diagnosticos FOR DELETE
  TO authenticated USING (user_id = auth.uid() OR is_admin());

-- ============================================================
-- TABLE: cosechas_publicadas
-- ============================================================
CREATE TABLE IF NOT EXISTS cosechas_publicadas (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  biohuerto_id uuid REFERENCES biohuertos(id) ON DELETE SET NULL,
  cultivo_id uuid REFERENCES cultivos(id) ON DELETE SET NULL,
  user_id uuid NOT NULL DEFAULT auth.uid() REFERENCES auth.users(id) ON DELETE CASCADE,
  producto text NOT NULL,
  descripcion text DEFAULT '',
  cantidad numeric(10,2) NOT NULL,
  unidad text NOT NULL DEFAULT 'kg',
  precio_referencial numeric(10,2),
  fecha_cosecha date NOT NULL,
  foto_url text DEFAULT '',
  contacto text DEFAULT '',
  disponible boolean NOT NULL DEFAULT true,
  created_at timestamptz DEFAULT now(),
  updated_at timestamptz DEFAULT now()
);

ALTER TABLE cosechas_publicadas ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "cosechas_select_all_auth" ON cosechas_publicadas;
CREATE POLICY "cosechas_select_all_auth" ON cosechas_publicadas FOR SELECT
  TO authenticated USING (disponible = true OR user_id = auth.uid() OR is_admin());

DROP POLICY IF EXISTS "cosechas_insert_own" ON cosechas_publicadas;
CREATE POLICY "cosechas_insert_own" ON cosechas_publicadas FOR INSERT
  TO authenticated WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "cosechas_update_own" ON cosechas_publicadas;
CREATE POLICY "cosechas_update_own" ON cosechas_publicadas FOR UPDATE
  TO authenticated USING (user_id = auth.uid() OR is_admin()) WITH CHECK (user_id = auth.uid() OR is_admin());

DROP POLICY IF EXISTS "cosechas_delete_own" ON cosechas_publicadas;
CREATE POLICY "cosechas_delete_own" ON cosechas_publicadas FOR DELETE
  TO authenticated USING (user_id = auth.uid() OR is_admin());

-- ============================================================
-- TABLE: trazabilidad
-- ============================================================
CREATE TABLE IF NOT EXISTS trazabilidad (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  cultivo_id uuid NOT NULL REFERENCES cultivos(id) ON DELETE CASCADE,
  user_id uuid NOT NULL DEFAULT auth.uid() REFERENCES auth.users(id) ON DELETE CASCADE,
  tipo_practica text NOT NULL DEFAULT 'otro' CHECK (tipo_practica IN ('compost','sin_agroquimicos','riego_eficiente','control_biologico','rotacion','compostaje','lombricomposta','otro')),
  descripcion text DEFAULT '',
  fecha_aplicacion date NOT NULL DEFAULT CURRENT_DATE,
  certificable boolean NOT NULL DEFAULT false,
  created_at timestamptz DEFAULT now()
);

ALTER TABLE trazabilidad ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "trazabilidad_select_own" ON trazabilidad;
CREATE POLICY "trazabilidad_select_own" ON trazabilidad FOR SELECT
  TO authenticated USING (user_id = auth.uid() OR is_admin());

DROP POLICY IF EXISTS "trazabilidad_insert_own" ON trazabilidad;
CREATE POLICY "trazabilidad_insert_own" ON trazabilidad FOR INSERT
  TO authenticated WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "trazabilidad_update_own" ON trazabilidad;
CREATE POLICY "trazabilidad_update_own" ON trazabilidad FOR UPDATE
  TO authenticated USING (user_id = auth.uid() OR is_admin()) WITH CHECK (user_id = auth.uid() OR is_admin());

DROP POLICY IF EXISTS "trazabilidad_delete_own" ON trazabilidad;
CREATE POLICY "trazabilidad_delete_own" ON trazabilidad FOR DELETE
  TO authenticated USING (user_id = auth.uid() OR is_admin());

-- ============================================================
-- TABLE: costos_produccion
-- ============================================================
CREATE TABLE IF NOT EXISTS costos_produccion (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  cultivo_id uuid NOT NULL REFERENCES cultivos(id) ON DELETE CASCADE,
  user_id uuid NOT NULL DEFAULT auth.uid() REFERENCES auth.users(id) ON DELETE CASCADE,
  tipo text NOT NULL DEFAULT 'insumo' CHECK (tipo IN ('insumo','agua','mano_obra','herramientas','otro')),
  descripcion text NOT NULL,
  cantidad numeric(10,2) DEFAULT 1,
  unidad text DEFAULT 'unidad',
  costo_unitario numeric(10,2) NOT NULL DEFAULT 0,
  costo_total numeric(10,2) GENERATED ALWAYS AS (cantidad * costo_unitario) STORED,
  fecha date NOT NULL DEFAULT CURRENT_DATE,
  created_at timestamptz DEFAULT now()
);

ALTER TABLE costos_produccion ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "costos_select_own" ON costos_produccion;
CREATE POLICY "costos_select_own" ON costos_produccion FOR SELECT
  TO authenticated USING (user_id = auth.uid() OR is_admin());

DROP POLICY IF EXISTS "costos_insert_own" ON costos_produccion;
CREATE POLICY "costos_insert_own" ON costos_produccion FOR INSERT
  TO authenticated WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "costos_update_own" ON costos_produccion;
CREATE POLICY "costos_update_own" ON costos_produccion FOR UPDATE
  TO authenticated USING (user_id = auth.uid() OR is_admin()) WITH CHECK (user_id = auth.uid() OR is_admin());

DROP POLICY IF EXISTS "costos_delete_own" ON costos_produccion;
CREATE POLICY "costos_delete_own" ON costos_produccion FOR DELETE
  TO authenticated USING (user_id = auth.uid() OR is_admin());

-- ============================================================
-- INDEXES
-- ============================================================
CREATE INDEX IF NOT EXISTS idx_biohuertos_user ON biohuertos(user_id);
CREATE INDEX IF NOT EXISTS idx_cultivos_biohuerto ON cultivos(biohuerto_id);
CREATE INDEX IF NOT EXISTS idx_cultivos_user ON cultivos(user_id);
CREATE INDEX IF NOT EXISTS idx_monitoreo_biohuerto ON monitoreo_registros(biohuerto_id);
CREATE INDEX IF NOT EXISTS idx_alertas_user ON alertas(user_id);
CREATE INDEX IF NOT EXISTS idx_alertas_fecha ON alertas(fecha_programada);
CREATE INDEX IF NOT EXISTS idx_cosechas_disponible ON cosechas_publicadas(disponible);
CREATE INDEX IF NOT EXISTS idx_trazabilidad_cultivo ON trazabilidad(cultivo_id);
CREATE INDEX IF NOT EXISTS idx_costos_cultivo ON costos_produccion(cultivo_id);

-- ============================================================
-- TRIGGER: auto-create profile on signup
-- ============================================================
CREATE OR REPLACE FUNCTION handle_new_user()
RETURNS TRIGGER AS $$
BEGIN
  INSERT INTO public.profiles (id, nombre, apellidos, telefono, role)
  VALUES (
    NEW.id,
    COALESCE(NEW.raw_user_meta_data->>'nombre', ''),
    COALESCE(NEW.raw_user_meta_data->>'apellidos', ''),
    COALESCE(NEW.raw_user_meta_data->>'telefono', ''),
    COALESCE(NEW.raw_user_meta_data->>'role', 'comprador')
  )
  ON CONFLICT (id) DO NOTHING;
  RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW EXECUTE FUNCTION handle_new_user();


-- Crear una vista que ya incluya los JOINs
CREATE OR REPLACE VIEW cosechas_completas AS
SELECT 
  c.*,
  p.nombre as productor_nombre,
  p.apellidos as productor_apellidos,
  p.telefono as productor_telefono,
  b.nombre as biohuerto_nombre,
  b.ubicacion as biohuerto_ubicacion
FROM cosechas_publicadas c
LEFT JOIN profiles p ON c.user_id = p.id
LEFT JOIN biohuertos b ON c.biohuerto_id = b.id
WHERE c.disponible = true;