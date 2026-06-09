<script setup lang="ts">
import { ref, computed, onMounted } from 'vue'
import { supabase } from '../../lib/supabase'
import type { Biohuerto, Cultivo, EtapaCultivo } from '../../lib/types'

const cultivos = ref<(Cultivo & { biohuertos?: { nombre: string } })[]>([])
const biohuertos = ref<Biohuerto[]>([])
const loading = ref(true)
const showModal = ref(false)
const editingId = ref<string | null>(null)
const saving = ref(false)
const error = ref('')
const filterBiohuerto = ref('')
const filterEtapa = ref('')
const filterTemporada = ref('')

const etapas: { value: EtapaCultivo; label: string; color: string }[] = [
  { value: 'germinacion', label: 'Germinación', color: 'badge-gray' },
  { value: 'crecimiento', label: 'Crecimiento', color: 'badge-green' },
  { value: 'floracion', label: 'Floración', color: 'badge-yellow' },
  { value: 'fructificacion', label: 'Fructificación', color: 'badge-orange' },
  { value: 'cosecha', label: 'Cosecha', color: 'badge-blue' },
  { value: 'finalizado', label: 'Finalizado', color: 'badge-gray' },
]

const defaultForm = () => ({
  biohuerto_id: '', especie: '', variedad: '', fecha_siembra: '', fecha_cosecha_estimada: '',
  etapa: 'germinacion' as EtapaCultivo, cantidad: '', unidad_cantidad: 'kg', area_sembrada: '',
  temporada: '', notas: '', activo: true,
})
const form = ref(defaultForm())

const filtered = computed(() => cultivos.value.filter(c => {
  if (filterBiohuerto.value && c.biohuerto_id !== filterBiohuerto.value) return false
  if (filterEtapa.value && c.etapa !== filterEtapa.value) return false
  if (filterTemporada.value && !c.temporada.toLowerCase().includes(filterTemporada.value.toLowerCase())) return false
  return true
}))

const temporadas = computed(() => [...new Set(cultivos.value.map(c => c.temporada).filter(Boolean))])

async function load() {
  loading.value = true
  const [cv, bh] = await Promise.all([
    supabase.from('cultivos').select('*, biohuertos(nombre)').order('fecha_siembra', { ascending: false }),
    supabase.from('biohuertos').select('id, nombre').eq('activo', true)
  ])
  cultivos.value = (cv.data ?? []) as typeof cultivos.value
  biohuertos.value = (bh.data ?? []) as Biohuerto[]
  loading.value = false
}

function openCreate() {
  editingId.value = null
  form.value = defaultForm()
  if (biohuertos.value.length === 1) form.value.biohuerto_id = biohuertos.value[0].id
  showModal.value = true; error.value = ''
}

function openEdit(c: Cultivo) {
  editingId.value = c.id
  form.value = {
    biohuerto_id: c.biohuerto_id,
    especie: c.especie,
    variedad: c.variedad,
    fecha_siembra: c.fecha_siembra,
    fecha_cosecha_estimada: c.fecha_cosecha_estimada ?? '',
    etapa: c.etapa,
    cantidad: String(c.cantidad ?? ''),
    unidad_cantidad: c.unidad_cantidad,
    area_sembrada: String(c.area_sembrada ?? ''),
    temporada: c.temporada,
    notas: c.notas,
    activo: c.activo,
  }
  showModal.value = true; error.value = ''
}

async function save() {
  if (!form.value.biohuerto_id || !form.value.especie || !form.value.fecha_siembra) {
    error.value = 'Biohuerto, especie y fecha de siembra son obligatorios.'; return
  }
  saving.value = true; error.value = ''
  const payload = {
    biohuerto_id: form.value.biohuerto_id,
    especie: form.value.especie.trim(),
    variedad: form.value.variedad.trim(),
    fecha_siembra: form.value.fecha_siembra,
    fecha_cosecha_estimada: form.value.fecha_cosecha_estimada || null,
    etapa: form.value.etapa,
    cantidad: form.value.cantidad ? Number(form.value.cantidad) : null,
    unidad_cantidad: form.value.unidad_cantidad,
    area_sembrada: form.value.area_sembrada ? Number(form.value.area_sembrada) : null,
    temporada: form.value.temporada.trim(),
    notas: form.value.notas.trim(),
    activo: form.value.activo,
    updated_at: new Date().toISOString(),
  }
  try {
    if (editingId.value) {
      const { error: e } = await supabase.from('cultivos').update(payload).eq('id', editingId.value)
      if (e) throw e
    } else {
      const { error: e } = await supabase.from('cultivos').insert(payload)
      if (e) throw e
    }
    showModal.value = false; await load()
  } catch (e: unknown) {
    error.value = e instanceof Error ? e.message : String(e)
  } finally {
    saving.value = false
  }
}

function etapaInfo(e: string) {
  return etapas.find(x => x.value === e) ?? { label: e, color: 'badge-gray' }
}
function formatDate(d: string | null) {
  if (!d) return '-'
  return new Date(d + 'T00:00:00').toLocaleDateString('es-PE', { day: '2-digit', month: 'short', year: 'numeric' })
}

onMounted(load)
</script>

<template>
  <div>
    <div class="page-header flex items-center justify-between">
      <div>
        <h1 class="page-title">Cultivos</h1>
        <p class="page-subtitle">Registro y ciclo productivo</p>
      </div>
      <button class="btn-primary" @click="openCreate" :disabled="biohuertos.length === 0">+ Nuevo cultivo</button>
    </div>

    <div v-if="biohuertos.length === 0 && !loading" class="alert-warning mb-4">
      <span>⚠️</span>
      <span>Debes crear un biohuerto primero para registrar cultivos.</span>
    </div>

    <!-- Filters -->
    <div class="card mb-4">
      <div class="card-body">
        <div class="grid grid-cols-1 sm:grid-cols-3 gap-3">
          <select v-model="filterBiohuerto" class="input">
            <option value="">Todos los biohuertos</option>
            <option v-for="b in biohuertos" :key="b.id" :value="b.id">{{ b.nombre }}</option>
          </select>
          <select v-model="filterEtapa" class="input">
            <option value="">Todas las etapas</option>
            <option v-for="e in etapas" :key="e.value" :value="e.value">{{ e.label }}</option>
          </select>
          <input v-model="filterTemporada" type="text" class="input" placeholder="Buscar por temporada..." />
        </div>
      </div>
    </div>

    <div v-if="loading" class="flex justify-center py-16 text-gray-400">
      <div class="text-center"><div class="text-4xl mb-2">🌱</div><div class="text-sm">Cargando...</div></div>
    </div>

    <div v-else-if="filtered.length === 0" class="empty-state">
      <div class="empty-icon">🌱</div>
      <div class="empty-title">{{ cultivos.length === 0 ? 'Aún no hay cultivos registrados' : 'Sin resultados' }}</div>
      <button v-if="cultivos.length === 0 && biohuertos.length > 0" class="btn-primary mt-4" @click="openCreate">Registrar cultivo</button>
    </div>

    <div v-else class="card">
      <div class="table-wrapper">
        <table class="table">
          <thead>
            <tr>
              <th>Especie / Variedad</th>
              <th>Biohuerto</th>
              <th>Siembra</th>
              <th>Cosecha estimada</th>
              <th>Etapa</th>
              <th>Temporada</th>
              <th>Área (m²)</th>
              <th></th>
            </tr>
          </thead>
          <tbody>
            <tr v-for="c in filtered" :key="c.id">
              <td>
                <div class="font-medium text-gray-900">{{ c.especie }}</div>
                <div v-if="c.variedad" class="text-xs text-gray-400">{{ c.variedad }}</div>
              </td>
              <td class="text-gray-600">{{ c.biohuertos?.nombre ?? '-' }}</td>
              <td class="text-gray-600">{{ formatDate(c.fecha_siembra) }}</td>
              <td class="text-gray-600">{{ formatDate(c.fecha_cosecha_estimada) }}</td>
              <td><span :class="etapaInfo(c.etapa).color">{{ etapaInfo(c.etapa).label }}</span></td>
              <td class="text-gray-500 text-xs">{{ c.temporada || '-' }}</td>
              <td class="text-gray-600">{{ c.area_sembrada ?? '-' }}</td>
              <td>
                <button class="btn-secondary btn-sm" @click="openEdit(c)">Editar</button>
              </td>
            </tr>
          </tbody>
        </table>
      </div>
    </div>

    <!-- Modal -->
    <div v-if="showModal" class="modal-overlay" @click.self="showModal = false">
      <div class="modal modal-lg">
        <div class="modal-header">
          <h3 class="section-title">{{ editingId ? 'Editar cultivo' : 'Nuevo cultivo' }}</h3>
          <button class="text-gray-400 hover:text-gray-600 text-xl" @click="showModal = false">✕</button>
        </div>
        <div class="modal-body space-y-4">
          <div v-if="error" class="alert-error"><span>⚠️</span><span>{{ error }}</span></div>

          <div class="form-group">
            <label class="label">Biohuerto *</label>
            <select v-model="form.biohuerto_id" class="input">
              <option value="">Selecciona un biohuerto</option>
              <option v-for="b in biohuertos" :key="b.id" :value="b.id">{{ b.nombre }}</option>
            </select>
          </div>

          <div class="form-grid">
            <div class="form-group">
              <label class="label">Especie / Cultivo *</label>
              <input v-model="form.especie" type="text" class="input" placeholder="Ej. Lechuga, Tomate..." />
            </div>
            <div class="form-group">
              <label class="label">Variedad</label>
              <input v-model="form.variedad" type="text" class="input" placeholder="Ej. Romana, Cherry..." />
            </div>
          </div>

          <div class="form-grid">
            <div class="form-group">
              <label class="label">Fecha de siembra *</label>
              <input v-model="form.fecha_siembra" type="date" class="input" />
            </div>
            <div class="form-group">
              <label class="label">Fecha estimada de cosecha</label>
              <input v-model="form.fecha_cosecha_estimada" type="date" class="input" />
            </div>
          </div>

          <div class="form-grid">
            <div class="form-group">
              <label class="label">Etapa actual *</label>
              <select v-model="form.etapa" class="input">
                <option v-for="e in etapas" :key="e.value" :value="e.value">{{ e.label }}</option>
              </select>
            </div>
            <div class="form-group">
              <label class="label">Temporada / Campaña</label>
              <input v-model="form.temporada" type="text" class="input" placeholder="Ej. 2026-I" />
            </div>
          </div>

          <div class="form-grid">
            <div class="form-group">
              <label class="label">Cantidad estimada</label>
              <div class="flex gap-2">
                <input v-model="form.cantidad" type="number" class="input" placeholder="0" min="0" step="0.1" />
                <select v-model="form.unidad_cantidad" class="input w-24">
                  <option>kg</option><option>g</option><option>unidades</option><option>atados</option><option>cajas</option>
                </select>
              </div>
            </div>
            <div class="form-group">
              <label class="label">Área sembrada (m²)</label>
              <input v-model="form.area_sembrada" type="number" class="input" placeholder="0" min="0" step="0.01" />
            </div>
          </div>

          <div class="form-group">
            <label class="label">Notas</label>
            <textarea v-model="form.notas" class="input" rows="2" placeholder="Observaciones, cuidados especiales..."></textarea>
          </div>
        </div>
        <div class="modal-footer">
          <button class="btn-secondary" @click="showModal = false">Cancelar</button>
          <button class="btn-primary" :disabled="saving" @click="save">
            {{ saving ? 'Guardando...' : 'Guardar' }}
          </button>
        </div>
      </div>
    </div>
  </div>
</template>
