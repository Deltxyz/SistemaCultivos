<script setup lang="ts">
import { ref, computed, onMounted } from 'vue'
import { supabase } from '../../lib/supabase'
import type { Biohuerto, Cultivo, Alerta, CosechaPublicada, Trazabilidad, CostoProduccion, MonitoreoRegistro } from '../../lib/types'

const loading = ref(true)
const biohuertos = ref<Biohuerto[]>([])
const cultivos = ref<Cultivo[]>([])
const alertas = ref<Alerta[]>([])
const cosechas = ref<CosechaPublicada[]>([])
const trazabilidad = ref<Trazabilidad[]>([])
const costos = ref<CostoProduccion[]>([])
const monitoreo = ref<MonitoreoRegistro[]>([])
const filterBio = ref('')

const activeCultivos = computed(() => cultivos.value.filter(c => c.activo && c.etapa !== 'finalizado'))
const alertasPendientes = computed(() => alertas.value.filter(a => !a.completada))
const cosechasDisponibles = computed(() => cosechas.value.filter(c => c.disponible))
const totalCostos = computed(() => costos.value.reduce((s, c) => s + (c.costo_total ?? 0), 0))

const cultivosByBio = computed(() => {
  const all = filterBio.value ? cultivos.value.filter(c => c.biohuerto_id === filterBio.value) : cultivos.value
  return all
})

const practicaStats = computed(() => {
  const stats: Record<string, number> = {}
  trazabilidad.value.forEach(t => {
    stats[t.tipo_practica] = (stats[t.tipo_practica] ?? 0) + 1
  })
  return Object.entries(stats).map(([k, v]) => ({ tipo: k, count: v })).sort((a, b) => b.count - a.count)
})

const costosByTipo = computed(() => {
  const stats: Record<string, number> = {}
  costos.value.forEach(c => {
    stats[c.tipo] = (stats[c.tipo] ?? 0) + (c.costo_total ?? 0)
  })
  return Object.entries(stats).map(([k, v]) => ({ tipo: k, total: v })).sort((a, b) => b.total - a.total)
})

const etapaStats = computed(() => {
  const stats: Record<string, number> = {}
  activeCultivos.value.forEach(c => {
    stats[c.etapa] = (stats[c.etapa] ?? 0) + 1
  })
  return Object.entries(stats).map(([k, v]) => ({ etapa: k, count: v }))
})

const practicasSostenibles = computed(() => trazabilidad.value.length)
const indicadorSostenibilidad = computed(() => {
  if (practicasSostenibles.value === 0) return 'rojo'
  if (practicasSostenibles.value < 3) return 'amarillo'
  return 'verde'
})

const semaforo = computed(() => ({
  rojo: { label: 'Inicio', color: 'text-red-600 bg-red-100', icon: '🔴' },
  amarillo: { label: 'En progreso', color: 'text-earth-700 bg-earth-100', icon: '🟡' },
  verde: { label: 'Sostenible', color: 'text-primary-700 bg-primary-100', icon: '🟢' },
}[indicadorSostenibilidad.value]))

const consumoAgua = computed(() => {
  const aguaRecs = monitoreo.value.filter(m => m.nivel_agua !== null)
  if (!aguaRecs.length) return null
  const avg = aguaRecs.reduce((s, m) => s + (m.nivel_agua ?? 0), 0) / aguaRecs.length
  return avg.toFixed(1)
})

async function loadData() {
  loading.value = true
  const [bh, cv, al, ch, tr, co, mo] = await Promise.all([
    supabase.from('biohuertos').select('*'),
    supabase.from('cultivos').select('*'),
    supabase.from('alertas').select('*'),
    supabase.from('cosechas_publicadas').select('*'),
    supabase.from('trazabilidad').select('*'),
    supabase.from('costos_produccion').select('*'),
    supabase.from('monitoreo_registros').select('*').order('fecha_registro', { ascending: false }).limit(50),
  ])
  biohuertos.value = (bh.data ?? []) as Biohuerto[]
  cultivos.value = (cv.data ?? []) as Cultivo[]
  alertas.value = (al.data ?? []) as Alerta[]
  cosechas.value = (ch.data ?? []) as CosechaPublicada[]
  trazabilidad.value = (tr.data ?? []) as Trazabilidad[]
  costos.value = (co.data ?? []) as CostoProduccion[]
  monitoreo.value = (mo.data ?? []) as MonitoreoRegistro[]
  loading.value = false
}

function downloadReport() {
  const lines = [
    '=== REPORTE RESUMEN - BIOHUERTOS URBANOS ===',
    `Fecha: ${new Date().toLocaleDateString('es-PE', { weekday: 'long', year: 'numeric', month: 'long', day: 'numeric' })}`,
    '',
    '--- INDICADORES GENERALES ---',
    `Biohuertos registrados: ${biohuertos.value.length}`,
    `Cultivos activos: ${activeCultivos.value.length}`,
    `Alertas pendientes: ${alertasPendientes.value.length}`,
    `Cosechas publicadas: ${cosechasDisponibles.value.length}`,
    `Costo total acumulado: S/ ${totalCostos.value.toFixed(2)}`,
    `Prácticas sostenibles: ${practicasSostenibles.value}`,
    '',
    '--- INDICADOR DE SOSTENIBILIDAD ---',
    `Semáforo ambiental: ${semaforo.value.icon} ${semaforo.value.label}`,
    `Consumo de agua (nivel promedio): ${consumoAgua.value ?? 'Sin datos'}%`,
    '',
    '--- DISTRIBUCIÓN DE CULTIVOS POR ETAPA ---',
    ...etapaStats.value.map(e => `  ${e.etapa}: ${e.count} cultivo(s)`),
    '',
    '--- PRÁCTICAS SOSTENIBLES APLICADAS ---',
    ...practicaStats.value.map(p => `  ${p.tipo}: ${p.count} vez/veces`),
    '',
    '--- COSTOS POR CATEGORÍA ---',
    ...costosByTipo.value.map(c => `  ${c.tipo}: S/ ${c.total.toFixed(2)}`),
    `  TOTAL: S/ ${totalCostos.value.toFixed(2)}`,
    '',
    '--- PRÓXIMAS COSECHAS ---',
    ...cultivos.value
      .filter(c => c.fecha_cosecha_estimada && c.activo)
      .slice(0, 5)
      .map(c => `  ${c.especie}: ${c.fecha_cosecha_estimada}`),
    '',
    '=== FIN DEL REPORTE ===',
    'Generado por: BioHuertos USAT 2026',
  ]
  const content = lines.join('\n')
  const blob = new Blob([content], { type: 'text/plain;charset=utf-8' })
  const url = URL.createObjectURL(blob)
  const a = document.createElement('a')
  a.href = url
  a.download = `reporte-biohuertos-${new Date().toISOString().slice(0, 10)}.txt`
  a.click()
  URL.revokeObjectURL(url)
}

function etapaLabel(e: string) {
  const labels: Record<string, string> = {
    germinacion: 'Germinación', crecimiento: 'Crecimiento', floracion: 'Floración',
    fructificacion: 'Fructificación', cosecha: 'Cosecha', finalizado: 'Finalizado'
  }
  return labels[e] ?? e
}
function practicaLabel(p: string) {
  const labels: Record<string, string> = {
    compost: 'Compost', lombricomposta: 'Lombricomposta', compostaje: 'Compostaje',
    sin_agroquimicos: 'Sin agroquímicos', riego_eficiente: 'Riego eficiente',
    control_biologico: 'Control biológico', rotacion: 'Rotación', otro: 'Otra'
  }
  return labels[p] ?? p
}
function costoLabel(c: string) {
  const labels: Record<string, string> = { insumo: 'Insumos', agua: 'Agua', mano_obra: 'Mano de obra', herramientas: 'Herramientas', otro: 'Otros' }
  return labels[c] ?? c
}
function formatDate(d: string | null) {
  if (!d) return '-'
  return new Date(d + 'T00:00:00').toLocaleDateString('es-PE', { day: '2-digit', month: 'short' })
}

onMounted(loadData)
</script>

<template>
  <div>
    <div class="page-header flex items-center justify-between">
      <div>
        <h1 class="page-title">Reportes e Indicadores</h1>
        <p class="page-subtitle">Toma de decisiones basada en datos</p>
      </div>
      <button class="btn-primary" @click="downloadReport">📥 Descargar reporte</button>
    </div>

    <div v-if="loading" class="flex justify-center py-16 text-gray-400">
      <div class="text-center"><div class="text-4xl mb-2">📋</div><div class="text-sm">Cargando...</div></div>
    </div>

    <template v-else>
      <!-- KPI Cards -->
      <div class="grid grid-cols-2 sm:grid-cols-3 lg:grid-cols-6 gap-4 mb-6">
        <div class="card p-4 text-center">
          <div class="text-2xl mb-1">🌿</div>
          <div class="text-2xl font-bold text-gray-900">{{ biohuertos.length }}</div>
          <div class="text-xs text-gray-500">Biohuertos</div>
        </div>
        <div class="card p-4 text-center">
          <div class="text-2xl mb-1">🌱</div>
          <div class="text-2xl font-bold text-primary-600">{{ activeCultivos.length }}</div>
          <div class="text-xs text-gray-500">Cultivos activos</div>
        </div>
        <div class="card p-4 text-center">
          <div class="text-2xl mb-1">🔔</div>
          <div class="text-2xl font-bold text-earth-600">{{ alertasPendientes.length }}</div>
          <div class="text-xs text-gray-500">Alertas pendientes</div>
        </div>
        <div class="card p-4 text-center">
          <div class="text-2xl mb-1">🥬</div>
          <div class="text-2xl font-bold text-blue-600">{{ cosechasDisponibles.length }}</div>
          <div class="text-xs text-gray-500">Cosechas disponibles</div>
        </div>
        <div class="card p-4 text-center">
          <div class="text-2xl mb-1">💰</div>
          <div class="text-lg font-bold text-gray-900">S/ {{ totalCostos.toFixed(0) }}</div>
          <div class="text-xs text-gray-500">Costos acumulados</div>
        </div>
        <div class="card p-4 text-center">
          <div class="text-2xl mb-1">♻️</div>
          <div class="text-2xl font-bold text-primary-600">{{ practicasSostenibles }}</div>
          <div class="text-xs text-gray-500">Prácticas sostenibles</div>
        </div>
      </div>

      <!-- Sostenibilidad semáforo + agua -->
      <div class="grid grid-cols-1 lg:grid-cols-2 gap-4 mb-6">
        <div class="card p-5">
          <h3 class="section-title mb-4">Semáforo ambiental</h3>
          <div class="flex items-center gap-4">
            <div class="w-16 h-16 rounded-2xl flex items-center justify-center text-3xl" :class="semaforo.color">
              {{ semaforo.icon }}
            </div>
            <div>
              <div class="text-xl font-bold text-gray-900">{{ semaforo.label }}</div>
              <div class="text-sm text-gray-500 mt-1">
                {{ practicasSostenibles }} práctica{{ practicasSostenibles !== 1 ? 's' : '' }} sostenible{{ practicasSostenibles !== 1 ? 's' : '' }} registrada{{ practicasSostenibles !== 1 ? 's' : '' }}
              </div>
            </div>
          </div>
          <div class="mt-4 bg-gray-50 rounded-xl p-3">
            <div class="text-xs text-gray-500 mb-2">Nivel de sostenibilidad</div>
            <div class="flex items-center gap-2">
              <div class="flex-1 bg-gray-200 rounded-full h-2">
                <div
                  class="h-2 rounded-full transition-all"
                  :class="indicadorSostenibilidad === 'verde' ? 'bg-primary-500' : indicadorSostenibilidad === 'amarillo' ? 'bg-earth-400' : 'bg-red-400'"
                  :style="{ width: Math.min(practicasSostenibles * 10, 100) + '%' }"
                ></div>
              </div>
              <span class="text-xs font-medium text-gray-600">{{ Math.min(practicasSostenibles * 10, 100) }}%</span>
            </div>
          </div>
        </div>

        <div class="card p-5">
          <h3 class="section-title mb-4">Consumo estimado de agua</h3>
          <div v-if="consumoAgua === null" class="empty-state py-4">
            <div class="empty-icon text-3xl">💦</div>
            <div class="empty-title text-sm">Sin datos de monitoreo</div>
          </div>
          <div v-else>
            <div class="text-4xl font-bold text-blue-600 mb-1">{{ consumoAgua }}%</div>
            <div class="text-sm text-gray-500 mb-4">Nivel promedio de agua (últimos registros)</div>
            <div class="bg-blue-50 rounded-xl p-3">
              <div class="flex items-center gap-3 text-sm">
                <span class="text-2xl">💧</span>
                <span class="text-blue-700">
                  {{ Number(consumoAgua) < 30 ? 'Nivel bajo — considera riego adicional' :
                     Number(consumoAgua) > 80 ? 'Nivel alto — riesgo de encharcamiento' :
                     'Nivel óptimo para la mayoría de cultivos' }}
                </span>
              </div>
            </div>
          </div>
        </div>
      </div>

      <!-- Charts row -->
      <div class="grid grid-cols-1 lg:grid-cols-3 gap-4 mb-6">
        <!-- Cultivos por etapa -->
        <div class="card p-5">
          <h3 class="section-title mb-4">Cultivos por etapa</h3>
          <div v-if="etapaStats.length === 0" class="text-sm text-gray-400 py-4 text-center">Sin cultivos activos</div>
          <div v-else class="space-y-3">
            <div v-for="e in etapaStats" :key="e.etapa">
              <div class="flex justify-between text-xs text-gray-600 mb-1">
                <span>{{ etapaLabel(e.etapa) }}</span>
                <span class="font-medium">{{ e.count }}</span>
              </div>
              <div class="bg-gray-100 rounded-full h-2">
                <div
                  class="bg-primary-500 h-2 rounded-full"
                  :style="{ width: (e.count / activeCultivos.length * 100) + '%' }"
                ></div>
              </div>
            </div>
          </div>
        </div>

        <!-- Prácticas sostenibles -->
        <div class="card p-5">
          <h3 class="section-title mb-4">Prácticas sostenibles</h3>
          <div v-if="practicaStats.length === 0" class="text-sm text-gray-400 py-4 text-center">Sin prácticas registradas</div>
          <div v-else class="space-y-3">
            <div v-for="p in practicaStats.slice(0, 6)" :key="p.tipo">
              <div class="flex justify-between text-xs text-gray-600 mb-1">
                <span>{{ practicaLabel(p.tipo) }}</span>
                <span class="font-medium">{{ p.count }}x</span>
              </div>
              <div class="bg-gray-100 rounded-full h-2">
                <div
                  class="bg-green-500 h-2 rounded-full"
                  :style="{ width: (p.count / Math.max(...practicaStats.map(x => x.count)) * 100) + '%' }"
                ></div>
              </div>
            </div>
          </div>
        </div>

        <!-- Costos por tipo -->
        <div class="card p-5">
          <h3 class="section-title mb-4">Costos por categoría</h3>
          <div v-if="costosByTipo.length === 0" class="text-sm text-gray-400 py-4 text-center">Sin costos registrados</div>
          <div v-else class="space-y-3">
            <div v-for="c in costosByTipo" :key="c.tipo">
              <div class="flex justify-between text-xs text-gray-600 mb-1">
                <span>{{ costoLabel(c.tipo) }}</span>
                <span class="font-medium">S/ {{ c.total.toFixed(2) }}</span>
              </div>
              <div class="bg-gray-100 rounded-full h-2">
                <div
                  class="bg-earth-400 h-2 rounded-full"
                  :style="{ width: (c.total / Math.max(...costosByTipo.map(x => x.total)) * 100) + '%' }"
                ></div>
              </div>
            </div>
          </div>
        </div>
      </div>

      <!-- Próximas cosechas -->
      <div class="card">
        <div class="card-header">
          <h3 class="section-title">Próximas cosechas estimadas</h3>
        </div>
        <div class="card-body">
          <div v-if="!cultivos.filter(c => c.fecha_cosecha_estimada && c.activo).length" class="text-sm text-gray-400 py-4 text-center">
            Sin fechas de cosecha registradas
          </div>
          <div v-else class="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-3">
            <div
              v-for="c in cultivos.filter(cv => cv.fecha_cosecha_estimada && cv.activo).sort((a, b) => (a.fecha_cosecha_estimada ?? '') > (b.fecha_cosecha_estimada ?? '') ? 1 : -1).slice(0, 8)"
              :key="c.id"
              class="bg-primary-50 rounded-xl p-3 flex items-center gap-3"
            >
              <div class="w-8 h-8 rounded-lg bg-primary-200 flex items-center justify-center text-sm font-bold text-primary-800 flex-shrink-0">
                {{ c.especie[0]?.toUpperCase() }}
              </div>
              <div class="min-w-0">
                <div class="text-xs font-semibold text-gray-800 truncate">{{ c.especie }}</div>
                <div class="text-xs text-primary-600 font-medium">{{ formatDate(c.fecha_cosecha_estimada) }}</div>
              </div>
            </div>
          </div>
        </div>
      </div>
    </template>
  </div>
</template>
