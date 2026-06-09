<script setup lang="ts">
import { ref, computed, onMounted } from 'vue'
import { supabase } from '../../lib/supabase'
import type { Biohuerto, Cultivo, Alerta, TipoAlerta, PrioridadAlerta } from '../../lib/types'

const alertas = ref<(Alerta & { biohuertos?: { nombre: string }; cultivos?: { especie: string } })[]>([])
const biohuertos = ref<Biohuerto[]>([])
const cultivos = ref<Cultivo[]>([])
const loading = ref(true)
const showModal = ref(false)
const editingId = ref<string | null>(null)
const saving = ref(false)
const error = ref('')
const filterCompletada = ref<string>('pendientes')
const filterPrioridad = ref('')

const tipoAlertas: { value: TipoAlerta; label: string; icon: string }[] = [
  { value: 'riego', label: 'Riego', icon: '💧' },
  { value: 'fertilizacion', label: 'Fertilización orgánica', icon: '🌿' },
  { value: 'control_preventivo', label: 'Control preventivo', icon: '🔍' },
  { value: 'cosecha', label: 'Cosecha', icon: '🥬' },
  { value: 'rotacion', label: 'Rotación de cultivos', icon: '🔄' },
  { value: 'otro', label: 'Otro', icon: '📌' },
]
const prioridades: { value: PrioridadAlerta; label: string }[] = [
  { value: 'baja', label: 'Baja' },
  { value: 'media', label: 'Media' },
  { value: 'alta', label: 'Alta' },
]

const defaultForm = () => ({
  biohuerto_id: '', cultivo_id: '', tipo: 'riego' as TipoAlerta,
  titulo: '', descripcion: '', fecha_programada: '', prioridad: 'media' as PrioridadAlerta,
})
const form = ref(defaultForm())

const filtered = computed(() => alertas.value.filter(a => {
  if (filterCompletada.value === 'pendientes' && a.completada) return false
  if (filterCompletada.value === 'completadas' && !a.completada) return false
  if (filterPrioridad.value && a.prioridad !== filterPrioridad.value) return false
  return true
}).sort((a, b) => {
  const pa: Record<string, number> = { alta: 0, media: 1, baja: 2 }
  if (pa[a.prioridad] !== pa[b.prioridad]) return pa[a.prioridad] - pa[b.prioridad]
  return new Date(a.fecha_programada).getTime() - new Date(b.fecha_programada).getTime()
}))

const pendingCount = computed(() => alertas.value.filter(a => !a.completada).length)
const cultivosByBio = computed(() =>
  form.value.biohuerto_id ? cultivos.value.filter(c => c.biohuerto_id === form.value.biohuerto_id) : cultivos.value
)

async function load() {
  loading.value = true
  const [av, bh, cv] = await Promise.all([
    supabase.from('alertas').select('*, biohuertos(nombre), cultivos(especie)').order('fecha_programada'),
    supabase.from('biohuertos').select('id, nombre').eq('activo', true),
    supabase.from('cultivos').select('id, especie, biohuerto_id').eq('activo', true),
  ])
  alertas.value = (av.data ?? []) as typeof alertas.value
  biohuertos.value = (bh.data ?? []) as Biohuerto[]
  cultivos.value = (cv.data ?? []) as Cultivo[]
  loading.value = false
}

function openCreate() {
  editingId.value = null
  form.value = defaultForm()
  if (biohuertos.value.length === 1) form.value.biohuerto_id = biohuertos.value[0].id
  showModal.value = true; error.value = ''
}

function openEdit(a: Alerta) {
  editingId.value = a.id
  form.value = {
    biohuerto_id: a.biohuerto_id, cultivo_id: a.cultivo_id ?? '',
    tipo: a.tipo, titulo: a.titulo, descripcion: a.descripcion,
    fecha_programada: a.fecha_programada.slice(0, 16), prioridad: a.prioridad,
  }
  showModal.value = true; error.value = ''
}

async function save() {
  if (!form.value.biohuerto_id || !form.value.titulo || !form.value.fecha_programada) {
    error.value = 'Biohuerto, título y fecha son obligatorios.'; return
  }
  saving.value = true; error.value = ''
  const payload = {
    biohuerto_id: form.value.biohuerto_id,
    cultivo_id: form.value.cultivo_id || null,
    tipo: form.value.tipo,
    titulo: form.value.titulo.trim(),
    descripcion: form.value.descripcion.trim(),
    fecha_programada: form.value.fecha_programada,
    prioridad: form.value.prioridad,
  }
  try {
    if (editingId.value) {
      const { error: e } = await supabase.from('alertas').update(payload).eq('id', editingId.value)
      if (e) throw e
    } else {
      const { error: e } = await supabase.from('alertas').insert(payload)
      if (e) throw e
    }
    showModal.value = false; await load()
  } catch (e: unknown) {
    error.value = e instanceof Error ? e.message : String(e)
  } finally { saving.value = false }
}

async function toggleComplete(a: Alerta) {
  await supabase.from('alertas').update({
    completada: !a.completada,
    fecha_completada: !a.completada ? new Date().toISOString() : null
  }).eq('id', a.id)
  await load()
}

async function deleteAlerta(id: string) {
  if (!confirm('¿Eliminar esta alerta?')) return
  await supabase.from('alertas').delete().eq('id', id)
  await load()
}

function prioridadClass(p: string) {
  if (p === 'alta') return 'badge-red'
  if (p === 'media') return 'badge-yellow'
  return 'badge-gray'
}
function tipoIcon(tipo: string) {
  return tipoAlertas.find(t => t.value === tipo)?.icon ?? '📌'
}
function isOverdue(fecha: string, completada: boolean) {
  return !completada && new Date(fecha) < new Date()
}
function formatDate(d: string) {
  return new Date(d).toLocaleString('es-PE', { day: '2-digit', month: 'short', hour: '2-digit', minute: '2-digit' })
}

onMounted(load)
</script>

<template>
  <div>
    <div class="page-header flex items-center justify-between">
      <div>
        <h1 class="page-title">Alertas y Recordatorios</h1>
        <p class="page-subtitle">{{ pendingCount }} alerta{{ pendingCount !== 1 ? 's' : '' }} pendiente{{ pendingCount !== 1 ? 's' : '' }}</p>
      </div>
      <button class="btn-primary" @click="openCreate">+ Nueva alerta</button>
    </div>

    <!-- Filters -->
    <div class="card mb-4">
      <div class="card-body flex flex-wrap gap-3">
        <div class="flex rounded-lg overflow-hidden border border-gray-200">
          <button
            v-for="opt in [{ v: 'todas', l: 'Todas' }, { v: 'pendientes', l: 'Pendientes' }, { v: 'completadas', l: 'Completadas' }]"
            :key="opt.v"
            class="px-3 py-1.5 text-sm font-medium transition-colors"
            :class="filterCompletada === opt.v ? 'bg-primary-600 text-white' : 'text-gray-600 hover:bg-gray-50'"
            @click="filterCompletada = opt.v"
          >
            {{ opt.l }}
          </button>
        </div>
        <select v-model="filterPrioridad" class="input w-36">
          <option value="">Todas las prioridades</option>
          <option v-for="p in prioridades" :key="p.value" :value="p.value">{{ p.label }}</option>
        </select>
      </div>
    </div>

    <div v-if="loading" class="flex justify-center py-16 text-gray-400">
      <div class="text-center"><div class="text-4xl mb-2">🔔</div><div class="text-sm">Cargando...</div></div>
    </div>

    <div v-else-if="filtered.length === 0" class="empty-state">
      <div class="empty-icon">🔔</div>
      <div class="empty-title">{{ alertas.length === 0 ? 'Sin alertas configuradas' : 'Sin alertas que coincidan' }}</div>
      <button v-if="alertas.length === 0" class="btn-primary mt-4" @click="openCreate">Crear alerta</button>
    </div>

    <div v-else class="space-y-3">
      <div
        v-for="a in filtered"
        :key="a.id"
        class="card p-4 flex items-start gap-4 transition-all"
        :class="{ 'opacity-60': a.completada }"
      >
        <div class="text-2xl flex-shrink-0 pt-0.5">{{ tipoIcon(a.tipo) }}</div>
        <div class="flex-1 min-w-0">
          <div class="flex flex-wrap items-center gap-2 mb-1">
            <span class="font-semibold text-gray-900 text-sm" :class="{ 'line-through text-gray-400': a.completada }">{{ a.titulo }}</span>
            <span :class="prioridadClass(a.prioridad)">{{ a.prioridad }}</span>
            <span v-if="isOverdue(a.fecha_programada, a.completada)" class="badge-red">Vencida</span>
          </div>
          <div class="text-xs text-gray-500 mb-1">
            {{ a.biohuertos?.nombre ?? '-' }}
            <span v-if="a.cultivos"> · {{ a.cultivos.especie }}</span>
          </div>
          <div v-if="a.descripcion" class="text-xs text-gray-500 mb-1 line-clamp-2">{{ a.descripcion }}</div>
          <div class="text-xs text-gray-400">📅 {{ formatDate(a.fecha_programada) }}</div>
        </div>
        <div class="flex items-center gap-2 flex-shrink-0">
          <button
            class="btn-sm"
            :class="a.completada ? 'btn-secondary' : 'btn-primary'"
            @click="toggleComplete(a)"
          >
            {{ a.completada ? '↩ Reabrir' : '✓ Completar' }}
          </button>
          <button class="btn-secondary btn-sm" @click="openEdit(a)">Editar</button>
          <button class="btn-sm btn text-red-500 hover:text-red-700 hover:bg-red-50" @click="deleteAlerta(a.id)">✕</button>
        </div>
      </div>
    </div>

    <!-- Modal -->
    <div v-if="showModal" class="modal-overlay" @click.self="showModal = false">
      <div class="modal">
        <div class="modal-header">
          <h3 class="section-title">{{ editingId ? 'Editar alerta' : 'Nueva alerta' }}</h3>
          <button class="text-gray-400 hover:text-gray-600 text-xl" @click="showModal = false">✕</button>
        </div>
        <div class="modal-body space-y-4">
          <div v-if="error" class="alert-error"><span>⚠️</span><span>{{ error }}</span></div>
          <div class="form-group">
            <label class="label">Tipo de alerta *</label>
            <div class="grid grid-cols-3 gap-2">
              <label
                v-for="t in tipoAlertas"
                :key="t.value"
                class="flex items-center gap-2 p-2.5 rounded-lg border cursor-pointer transition-all text-xs"
                :class="form.tipo === t.value ? 'border-primary-500 bg-primary-50 text-primary-700' : 'border-gray-200 hover:border-gray-300'"
              >
                <input v-model="form.tipo" type="radio" :value="t.value" class="hidden" />
                <span>{{ t.icon }}</span>
                <span class="font-medium">{{ t.label }}</span>
              </label>
            </div>
          </div>
          <div class="form-group">
            <label class="label">Título *</label>
            <input v-model="form.titulo" type="text" class="input" placeholder="Ej. Regar lechugas parcela A" />
          </div>
          <div class="form-grid">
            <div class="form-group">
              <label class="label">Biohuerto *</label>
              <select v-model="form.biohuerto_id" class="input">
                <option value="">Selecciona...</option>
                <option v-for="b in biohuertos" :key="b.id" :value="b.id">{{ b.nombre }}</option>
              </select>
            </div>
            <div class="form-group">
              <label class="label">Cultivo (opcional)</label>
              <select v-model="form.cultivo_id" class="input">
                <option value="">Sin cultivo</option>
                <option v-for="c in cultivosByBio" :key="c.id" :value="c.id">{{ c.especie }}</option>
              </select>
            </div>
          </div>
          <div class="form-grid">
            <div class="form-group">
              <label class="label">Fecha y hora programada *</label>
              <input v-model="form.fecha_programada" type="datetime-local" class="input" />
            </div>
            <div class="form-group">
              <label class="label">Prioridad *</label>
              <select v-model="form.prioridad" class="input">
                <option v-for="p in prioridades" :key="p.value" :value="p.value">{{ p.label }}</option>
              </select>
            </div>
          </div>
          <div class="form-group">
            <label class="label">Descripción</label>
            <textarea v-model="form.descripcion" class="input" rows="2" placeholder="Detalles de la tarea..."></textarea>
          </div>
        </div>
        <div class="modal-footer">
          <button class="btn-secondary" @click="showModal = false">Cancelar</button>
          <button class="btn-primary" :disabled="saving" @click="save">{{ saving ? 'Guardando...' : 'Guardar' }}</button>
        </div>
      </div>
    </div>
  </div>
</template>
