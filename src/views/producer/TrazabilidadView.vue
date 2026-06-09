<script setup lang="ts">
import { ref, computed, onMounted } from 'vue'
import { supabase } from '../../lib/supabase'
import type { Cultivo, Trazabilidad, CostoProduccion, TipoPractica, TipoCosto } from '../../lib/types'

const activeTab = ref<'trazabilidad' | 'costos'>('trazabilidad')
const cultivos = ref<Cultivo[]>([])
const trazabilidad = ref<(Trazabilidad & { cultivos?: { especie: string } })[]>([])
const costos = ref<(CostoProduccion & { cultivos?: { especie: string } })[]>([])
const loading = ref(true)
const showModal = ref(false)
const showCostoModal = ref(false)
const saving = ref(false)
const error = ref('')
const filterCultivo = ref('')

const practicas: { value: TipoPractica; label: string; icon: string }[] = [
  { value: 'compost', label: 'Compost', icon: '🌿' },
  { value: 'lombricomposta', label: 'Lombricomposta', icon: '🪱' },
  { value: 'compostaje', label: 'Compostaje', icon: '♻️' },
  { value: 'sin_agroquimicos', label: 'Sin agroquímicos', icon: '🚫' },
  { value: 'riego_eficiente', label: 'Riego eficiente', icon: '💧' },
  { value: 'control_biologico', label: 'Control biológico', icon: '🐞' },
  { value: 'rotacion', label: 'Rotación de cultivos', icon: '🔄' },
  { value: 'otro', label: 'Otra práctica', icon: '✅' },
]
const tiposCosto: { value: TipoCosto; label: string }[] = [
  { value: 'insumo', label: 'Insumo' },
  { value: 'agua', label: 'Agua' },
  { value: 'mano_obra', label: 'Mano de obra' },
  { value: 'herramientas', label: 'Herramientas' },
  { value: 'otro', label: 'Otro' },
]

const trazForm = ref({ cultivo_id: '', tipo_practica: 'compost' as TipoPractica, descripcion: '', fecha_aplicacion: new Date().toISOString().slice(0, 10), certificable: false })
const costoForm = ref({ cultivo_id: '', tipo: 'insumo' as TipoCosto, descripcion: '', cantidad: '1', unidad: 'unidad', costo_unitario: '', fecha: new Date().toISOString().slice(0, 10) })

const filteredTraz = computed(() => filterCultivo.value ? trazabilidad.value.filter(t => t.cultivo_id === filterCultivo.value) : trazabilidad.value)
const filteredCostos = computed(() => filterCultivo.value ? costos.value.filter(c => c.cultivo_id === filterCultivo.value) : costos.value)
const totalCostos = computed(() => filteredCostos.value.reduce((s, c) => s + (c.costo_total ?? 0), 0))

async function load() {
  loading.value = true
  const [cv, tv, costv] = await Promise.all([
    supabase.from('cultivos').select('id, especie, biohuerto_id').eq('activo', true),
    supabase.from('trazabilidad').select('*, cultivos(especie)').order('fecha_aplicacion', { ascending: false }),
    supabase.from('costos_produccion').select('*, cultivos(especie)').order('fecha', { ascending: false }),
  ])
  cultivos.value = (cv.data ?? []) as Cultivo[]
  trazabilidad.value = (tv.data ?? []) as typeof trazabilidad.value
  costos.value = (costv.data ?? []) as typeof costos.value
  loading.value = false
}

async function saveTraz() {
  if (!trazForm.value.cultivo_id) { error.value = 'Selecciona un cultivo.'; return }
  saving.value = true; error.value = ''
  try {
    const { error: e } = await supabase.from('trazabilidad').insert({
      cultivo_id: trazForm.value.cultivo_id,
      tipo_practica: trazForm.value.tipo_practica,
      descripcion: trazForm.value.descripcion.trim(),
      fecha_aplicacion: trazForm.value.fecha_aplicacion,
      certificable: trazForm.value.certificable,
    })
    if (e) throw e
    showModal.value = false; await load()
  } catch (e: unknown) {
    error.value = e instanceof Error ? e.message : String(e)
  } finally { saving.value = false }
}

async function saveCosto() {
  if (!costoForm.value.cultivo_id || !costoForm.value.descripcion || !costoForm.value.costo_unitario) {
    error.value = 'Cultivo, descripción y costo son obligatorios.'; return
  }
  saving.value = true; error.value = ''
  try {
    const { error: e } = await supabase.from('costos_produccion').insert({
      cultivo_id: costoForm.value.cultivo_id,
      tipo: costoForm.value.tipo,
      descripcion: costoForm.value.descripcion.trim(),
      cantidad: Number(costoForm.value.cantidad) || 1,
      unidad: costoForm.value.unidad,
      costo_unitario: Number(costoForm.value.costo_unitario),
      fecha: costoForm.value.fecha,
    })
    if (e) throw e
    showCostoModal.value = false; await load()
  } catch (e: unknown) {
    error.value = e instanceof Error ? e.message : String(e)
  } finally { saving.value = false }
}

async function deleteTraz(id: string) {
  if (!confirm('¿Eliminar esta práctica?')) return
  await supabase.from('trazabilidad').delete().eq('id', id); await load()
}
async function deleteCosto(id: string) {
  if (!confirm('¿Eliminar este costo?')) return
  await supabase.from('costos_produccion').delete().eq('id', id); await load()
}

function practicaInfo(v: string) {
  return practicas.find(p => p.value === v) ?? { label: v, icon: '✅' }
}
function formatDate(d: string) {
  return new Date(d + 'T00:00:00').toLocaleDateString('es-PE', { day: '2-digit', month: 'short', year: 'numeric' })
}

onMounted(load)
</script>

<template>
  <div>
    <div class="page-header">
      <h1 class="page-title">Trazabilidad y Costeo</h1>
      <p class="page-subtitle">Prácticas sostenibles y análisis de costos de producción</p>
    </div>

    <!-- Tabs -->
    <div class="flex gap-1 bg-gray-100 p-1 rounded-xl mb-6 w-fit">
      <button
        v-for="tab in [{ v: 'trazabilidad', l: '♻️ Trazabilidad' }, { v: 'costos', l: '💰 Costeo' }]"
        :key="tab.v"
        class="px-4 py-2 rounded-lg text-sm font-medium transition-all"
        :class="activeTab === tab.v ? 'bg-white text-gray-900 shadow-sm' : 'text-gray-500 hover:text-gray-700'"
        @click="activeTab = (tab.v as 'trazabilidad' | 'costos')"
      >
        {{ tab.l }}
      </button>
    </div>

    <!-- Filter -->
    <div class="card mb-4">
      <div class="card-body flex items-center gap-3 flex-wrap">
        <select v-model="filterCultivo" class="input max-w-xs">
          <option value="">Todos los cultivos</option>
          <option v-for="c in cultivos" :key="c.id" :value="c.id">{{ c.especie }}</option>
        </select>
        <button v-if="activeTab === 'trazabilidad'" class="btn-primary ml-auto" @click="showModal = true; error = ''">+ Registrar práctica</button>
        <button v-else class="btn-primary ml-auto" @click="showCostoModal = true; error = ''">+ Registrar costo</button>
      </div>
    </div>

    <!-- TRAZABILIDAD TAB -->
    <template v-if="activeTab === 'trazabilidad'">
      <div v-if="loading" class="flex justify-center py-16 text-gray-400">
        <div class="text-center"><div class="text-4xl mb-2">♻️</div><div class="text-sm">Cargando...</div></div>
      </div>
      <div v-else-if="filteredTraz.length === 0" class="empty-state">
        <div class="empty-icon">♻️</div>
        <div class="empty-title">Sin prácticas registradas</div>
        <div class="empty-desc mb-4">Registra las prácticas sostenibles que aplicas a tus cultivos.</div>
        <button class="btn-primary" @click="showModal = true">Registrar práctica</button>
      </div>
      <div v-else class="space-y-3">
        <div v-for="t in filteredTraz" :key="t.id" class="card p-4 flex items-start gap-4">
          <div class="w-10 h-10 rounded-xl bg-primary-100 flex items-center justify-center text-xl flex-shrink-0">
            {{ practicaInfo(t.tipo_practica).icon }}
          </div>
          <div class="flex-1 min-w-0">
            <div class="flex flex-wrap items-center gap-2 mb-1">
              <span class="font-medium text-gray-900 text-sm">{{ practicaInfo(t.tipo_practica).label }}</span>
              <span v-if="t.certificable" class="badge-green">Certificable</span>
              <span class="badge-gray text-xs">{{ t.cultivos?.especie ?? '-' }}</span>
            </div>
            <div v-if="t.descripcion" class="text-xs text-gray-500 mb-1">{{ t.descripcion }}</div>
            <div class="text-xs text-gray-400">📅 {{ formatDate(t.fecha_aplicacion) }}</div>
          </div>
          <button class="text-red-400 hover:text-red-600 text-sm flex-shrink-0" @click="deleteTraz(t.id)">Eliminar</button>
        </div>
      </div>
    </template>

    <!-- COSTOS TAB -->
    <template v-if="activeTab === 'costos'">
      <div v-if="filteredCostos.length > 0" class="card mb-4 p-5">
        <div class="flex items-center justify-between">
          <div>
            <div class="text-sm text-gray-500">Costo total acumulado</div>
            <div class="text-2xl font-bold text-gray-900">S/ {{ totalCostos.toFixed(2) }}</div>
          </div>
          <div class="w-12 h-12 rounded-xl bg-earth-100 flex items-center justify-center text-2xl">💰</div>
        </div>
      </div>

      <div v-if="loading" class="flex justify-center py-16 text-gray-400">
        <div class="text-center"><div class="text-4xl mb-2">💰</div><div class="text-sm">Cargando...</div></div>
      </div>
      <div v-else-if="filteredCostos.length === 0" class="empty-state">
        <div class="empty-icon">💰</div>
        <div class="empty-title">Sin costos registrados</div>
        <div class="empty-desc mb-4">Registra insumos, agua y mano de obra para calcular la rentabilidad.</div>
        <button class="btn-primary" @click="showCostoModal = true">Registrar costo</button>
      </div>
      <div v-else class="card">
        <div class="table-wrapper">
          <table class="table">
            <thead>
              <tr>
                <th>Cultivo</th>
                <th>Tipo</th>
                <th>Descripción</th>
                <th>Cantidad</th>
                <th>Costo Unit.</th>
                <th>Total</th>
                <th>Fecha</th>
                <th></th>
              </tr>
            </thead>
            <tbody>
              <tr v-for="c in filteredCostos" :key="c.id">
                <td class="font-medium">{{ c.cultivos?.especie ?? '-' }}</td>
                <td><span class="badge-gray">{{ c.tipo }}</span></td>
                <td class="text-gray-600 max-w-xs truncate">{{ c.descripcion }}</td>
                <td>{{ c.cantidad }} {{ c.unidad }}</td>
                <td>S/ {{ c.costo_unitario.toFixed(2) }}</td>
                <td class="font-semibold text-primary-700">S/ {{ c.costo_total.toFixed(2) }}</td>
                <td class="text-xs text-gray-400">{{ formatDate(c.fecha) }}</td>
                <td><button class="text-red-400 hover:text-red-600 text-sm" @click="deleteCosto(c.id)">✕</button></td>
              </tr>
            </tbody>
          </table>
        </div>
      </div>
    </template>

    <!-- Trazabilidad Modal -->
    <div v-if="showModal" class="modal-overlay" @click.self="showModal = false">
      <div class="modal">
        <div class="modal-header">
          <h3 class="section-title">Registrar práctica sostenible</h3>
          <button class="text-gray-400 hover:text-gray-600 text-xl" @click="showModal = false">✕</button>
        </div>
        <div class="modal-body space-y-4">
          <div v-if="error" class="alert-error"><span>⚠️</span><span>{{ error }}</span></div>
          <div class="form-group">
            <label class="label">Cultivo *</label>
            <select v-model="trazForm.cultivo_id" class="input">
              <option value="">Selecciona cultivo</option>
              <option v-for="c in cultivos" :key="c.id" :value="c.id">{{ c.especie }}</option>
            </select>
          </div>
          <div class="form-group">
            <label class="label">Práctica sostenible *</label>
            <div class="grid grid-cols-2 gap-2">
              <label
                v-for="p in practicas"
                :key="p.value"
                class="flex items-center gap-2 p-2.5 rounded-lg border cursor-pointer transition-all text-xs"
                :class="trazForm.tipo_practica === p.value ? 'border-primary-500 bg-primary-50 text-primary-700' : 'border-gray-200 hover:border-gray-300'"
              >
                <input v-model="trazForm.tipo_practica" type="radio" :value="p.value" class="hidden" />
                <span>{{ p.icon }}</span>
                <span class="font-medium">{{ p.label }}</span>
              </label>
            </div>
          </div>
          <div class="form-grid">
            <div class="form-group">
              <label class="label">Fecha de aplicación</label>
              <input v-model="trazForm.fecha_aplicacion" type="date" class="input" />
            </div>
            <div class="form-group flex items-end pb-1">
              <label class="flex items-center gap-2 cursor-pointer">
                <input v-model="trazForm.certificable" type="checkbox" class="rounded" />
                <span class="text-sm text-gray-700">Apta para certificación</span>
              </label>
            </div>
          </div>
          <div class="form-group">
            <label class="label">Descripción</label>
            <textarea v-model="trazForm.descripcion" class="input" rows="2" placeholder="Detalles de la práctica aplicada..."></textarea>
          </div>
        </div>
        <div class="modal-footer">
          <button class="btn-secondary" @click="showModal = false">Cancelar</button>
          <button class="btn-primary" :disabled="saving" @click="saveTraz">{{ saving ? 'Guardando...' : 'Registrar' }}</button>
        </div>
      </div>
    </div>

    <!-- Costo Modal -->
    <div v-if="showCostoModal" class="modal-overlay" @click.self="showCostoModal = false">
      <div class="modal">
        <div class="modal-header">
          <h3 class="section-title">Registrar costo de producción</h3>
          <button class="text-gray-400 hover:text-gray-600 text-xl" @click="showCostoModal = false">✕</button>
        </div>
        <div class="modal-body space-y-4">
          <div v-if="error" class="alert-error"><span>⚠️</span><span>{{ error }}</span></div>
          <div class="form-grid">
            <div class="form-group">
              <label class="label">Cultivo *</label>
              <select v-model="costoForm.cultivo_id" class="input">
                <option value="">Selecciona cultivo</option>
                <option v-for="c in cultivos" :key="c.id" :value="c.id">{{ c.especie }}</option>
              </select>
            </div>
            <div class="form-group">
              <label class="label">Tipo de costo *</label>
              <select v-model="costoForm.tipo" class="input">
                <option v-for="t in tiposCosto" :key="t.value" :value="t.value">{{ t.label }}</option>
              </select>
            </div>
          </div>
          <div class="form-group">
            <label class="label">Descripción *</label>
            <input v-model="costoForm.descripcion" type="text" class="input" placeholder="Ej. Compost orgánico, Manguera de riego..." />
          </div>
          <div class="form-grid">
            <div class="form-group">
              <label class="label">Cantidad</label>
              <div class="flex gap-2">
                <input v-model="costoForm.cantidad" type="number" class="input" placeholder="1" min="0" step="0.01" />
                <input v-model="costoForm.unidad" type="text" class="input w-24" placeholder="kg" />
              </div>
            </div>
            <div class="form-group">
              <label class="label">Costo unitario (S/) *</label>
              <input v-model="costoForm.costo_unitario" type="number" class="input" placeholder="0.00" min="0" step="0.01" />
            </div>
          </div>
          <div class="form-group">
            <label class="label">Fecha</label>
            <input v-model="costoForm.fecha" type="date" class="input" />
          </div>
          <div v-if="costoForm.cantidad && costoForm.costo_unitario" class="bg-primary-50 rounded-lg p-3 text-sm">
            <span class="text-gray-600">Total: </span>
            <span class="font-bold text-primary-700">S/ {{ (Number(costoForm.cantidad) * Number(costoForm.costo_unitario)).toFixed(2) }}</span>
          </div>
        </div>
        <div class="modal-footer">
          <button class="btn-secondary" @click="showCostoModal = false">Cancelar</button>
          <button class="btn-primary" :disabled="saving" @click="saveCosto">{{ saving ? 'Guardando...' : 'Registrar' }}</button>
        </div>
      </div>
    </div>
  </div>
</template>
