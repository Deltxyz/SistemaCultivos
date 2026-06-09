<script setup lang="ts">
import { ref, computed, onMounted } from 'vue'
import { supabase } from '../../lib/supabase'
import type { Biohuerto, Cultivo, MonitoreoRegistro } from '../../lib/types'

const registros = ref<(MonitoreoRegistro & { biohuertos?: { nombre: string }; cultivos?: { especie: string } })[]>([])
const biohuertos = ref<Biohuerto[]>([])
const cultivos = ref<Cultivo[]>([])
const loading = ref(true)
const showModal = ref(false)
const saving = ref(false)
const error = ref('')
const filterBio = ref('')

const form = ref({
  biohuerto_id: '', cultivo_id: '', fecha_registro: new Date().toISOString().slice(0, 16),
  humedad: '', temperatura: '', luminosidad: '', ph_suelo: '', nivel_agua: '',
  incidencias: '', notas: '',
})

const filteredRegistros = computed(() =>
  filterBio.value ? registros.value.filter(r => r.biohuerto_id === filterBio.value) : registros.value
)
const cultivosByBio = computed(() =>
  form.value.biohuerto_id ? cultivos.value.filter(c => c.biohuerto_id === form.value.biohuerto_id) : cultivos.value
)

async function load() {
  loading.value = true
  const [rv, bh, cv] = await Promise.all([
    supabase.from('monitoreo_registros').select('*, biohuertos(nombre), cultivos(especie)').order('fecha_registro', { ascending: false }).limit(100),
    supabase.from('biohuertos').select('id, nombre').eq('activo', true),
    supabase.from('cultivos').select('id, especie, biohuerto_id').eq('activo', true),
  ])
  registros.value = (rv.data ?? []) as typeof registros.value
  biohuertos.value = (bh.data ?? []) as Biohuerto[]
  cultivos.value = (cv.data ?? []) as Cultivo[]
  loading.value = false
}

function openCreate() {
  form.value = {
    biohuerto_id: biohuertos.value.length === 1 ? biohuertos.value[0].id : '',
    cultivo_id: '', fecha_registro: new Date().toISOString().slice(0, 16),
    humedad: '', temperatura: '', luminosidad: '', ph_suelo: '', nivel_agua: '',
    incidencias: '', notas: '',
  }
  showModal.value = true; error.value = ''
}

async function save() {
  if (!form.value.biohuerto_id) { error.value = 'Selecciona un biohuerto.'; return }
  saving.value = true; error.value = ''
  const payload = {
    biohuerto_id: form.value.biohuerto_id,
    cultivo_id: form.value.cultivo_id || null,
    fecha_registro: form.value.fecha_registro,
    humedad: form.value.humedad !== '' ? Number(form.value.humedad) : null,
    temperatura: form.value.temperatura !== '' ? Number(form.value.temperatura) : null,
    luminosidad: form.value.luminosidad !== '' ? Number(form.value.luminosidad) : null,
    ph_suelo: form.value.ph_suelo !== '' ? Number(form.value.ph_suelo) : null,
    nivel_agua: form.value.nivel_agua !== '' ? Number(form.value.nivel_agua) : null,
    incidencias: form.value.incidencias.trim(),
    notas: form.value.notas.trim(),
  }
  try {
    const { error: e } = await supabase.from('monitoreo_registros').insert(payload)
    if (e) throw e
    showModal.value = false; await load()
  } catch (e: unknown) {
    error.value = e instanceof Error ? e.message : String(e)
  } finally {
    saving.value = false
  }
}

async function deleteReg(id: string) {
  if (!confirm('¿Eliminar este registro?')) return
  await supabase.from('monitoreo_registros').delete().eq('id', id)
  await load()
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
        <h1 class="page-title">Monitoreo del Biohuerto</h1>
        <p class="page-subtitle">Registro de variables ambientales e incidencias</p>
      </div>
      <button class="btn-primary" @click="openCreate">+ Registrar monitoreo</button>
    </div>

    <!-- Filter -->
    <div class="card mb-4">
      <div class="card-body">
        <select v-model="filterBio" class="input max-w-xs">
          <option value="">Todos los biohuertos</option>
          <option v-for="b in biohuertos" :key="b.id" :value="b.id">{{ b.nombre }}</option>
        </select>
      </div>
    </div>

    <!-- Stats from last record -->
    <div v-if="filteredRegistros.length > 0" class="grid grid-cols-2 sm:grid-cols-5 gap-3 mb-6">
      <div v-for="(item, key) in { '💧 Humedad': filteredRegistros[0].humedad !== null ? filteredRegistros[0].humedad + '%' : '-', '🌡️ Temp.': filteredRegistros[0].temperatura !== null ? filteredRegistros[0].temperatura + '°C' : '-', '☀️ Lumin.': filteredRegistros[0].luminosidad !== null ? filteredRegistros[0].luminosidad + ' lux' : '-', '🧪 pH': filteredRegistros[0].ph_suelo !== null ? String(filteredRegistros[0].ph_suelo) : '-', '💦 Agua': filteredRegistros[0].nivel_agua !== null ? filteredRegistros[0].nivel_agua + '%' : '-' }" :key="key" class="card p-4 text-center">
        <div class="text-xs text-gray-500 mb-1">{{ key }}</div>
        <div class="text-lg font-bold text-gray-900">{{ item }}</div>
        <div class="text-xs text-gray-400 mt-1">Último registro</div>
      </div>
    </div>

    <div v-if="loading" class="flex justify-center py-16 text-gray-400">
      <div class="text-center"><div class="text-4xl mb-2">📊</div><div class="text-sm">Cargando...</div></div>
    </div>

    <div v-else-if="filteredRegistros.length === 0" class="empty-state">
      <div class="empty-icon">📊</div>
      <div class="empty-title">Sin registros de monitoreo</div>
      <div class="empty-desc mb-4">Comienza a registrar las variables de tu biohuerto.</div>
      <button class="btn-primary" @click="openCreate">Registrar ahora</button>
    </div>

    <div v-else class="card">
      <div class="table-wrapper">
        <table class="table">
          <thead>
            <tr>
              <th>Fecha y hora</th>
              <th>Biohuerto</th>
              <th>Cultivo</th>
              <th>💧 Humedad</th>
              <th>🌡️ Temp.</th>
              <th>☀️ Lumin.</th>
              <th>🧪 pH</th>
              <th>Incidencias</th>
              <th></th>
            </tr>
          </thead>
          <tbody>
            <tr v-for="r in filteredRegistros" :key="r.id">
              <td class="whitespace-nowrap text-xs text-gray-500">{{ formatDate(r.fecha_registro) }}</td>
              <td>{{ r.biohuertos?.nombre ?? '-' }}</td>
              <td class="text-gray-500">{{ r.cultivos?.especie ?? '-' }}</td>
              <td>{{ r.humedad !== null ? r.humedad + '%' : '-' }}</td>
              <td>{{ r.temperatura !== null ? r.temperatura + '°C' : '-' }}</td>
              <td>{{ r.luminosidad !== null ? r.luminosidad + ' lux' : '-' }}</td>
              <td>{{ r.ph_suelo !== null ? r.ph_suelo : '-' }}</td>
              <td class="max-w-xs truncate text-xs text-gray-500">{{ r.incidencias || '-' }}</td>
              <td>
                <button class="text-red-400 hover:text-red-600 text-sm" @click="deleteReg(r.id)">Eliminar</button>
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
          <h3 class="section-title">Nuevo registro de monitoreo</h3>
          <button class="text-gray-400 hover:text-gray-600 text-xl" @click="showModal = false">✕</button>
        </div>
        <div class="modal-body space-y-4">
          <div v-if="error" class="alert-error"><span>⚠️</span><span>{{ error }}</span></div>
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
                <option value="">Sin cultivo específico</option>
                <option v-for="c in cultivosByBio" :key="c.id" :value="c.id">{{ c.especie }}</option>
              </select>
            </div>
          </div>
          <div class="form-group">
            <label class="label">Fecha y hora *</label>
            <input v-model="form.fecha_registro" type="datetime-local" class="input" />
          </div>
          <div class="grid grid-cols-2 sm:grid-cols-3 gap-4">
            <div class="form-group">
              <label class="label">💧 Humedad (%)</label>
              <input v-model="form.humedad" type="number" class="input" placeholder="0-100" min="0" max="100" step="0.1" />
            </div>
            <div class="form-group">
              <label class="label">🌡️ Temperatura (°C)</label>
              <input v-model="form.temperatura" type="number" class="input" placeholder="Ej. 22.5" step="0.1" />
            </div>
            <div class="form-group">
              <label class="label">☀️ Luminosidad (lux)</label>
              <input v-model="form.luminosidad" type="number" class="input" placeholder="Ej. 5000" min="0" />
            </div>
            <div class="form-group">
              <label class="label">🧪 pH del suelo</label>
              <input v-model="form.ph_suelo" type="number" class="input" placeholder="1-14" min="0" max="14" step="0.1" />
            </div>
            <div class="form-group">
              <label class="label">💦 Nivel de agua (%)</label>
              <input v-model="form.nivel_agua" type="number" class="input" placeholder="0-100" min="0" max="100" step="0.1" />
            </div>
          </div>
          <div class="form-group">
            <label class="label">Incidencias observadas</label>
            <textarea v-model="form.incidencias" class="input" rows="2" placeholder="Plagas, enfermedades, condiciones anómalas..."></textarea>
          </div>
          <div class="form-group">
            <label class="label">Notas adicionales</label>
            <textarea v-model="form.notas" class="input" rows="2" placeholder="Observaciones generales..."></textarea>
          </div>
        </div>
        <div class="modal-footer">
          <button class="btn-secondary" @click="showModal = false">Cancelar</button>
          <button class="btn-primary" :disabled="saving" @click="save">{{ saving ? 'Guardando...' : 'Registrar' }}</button>
        </div>
      </div>
    </div>
  </div>
</template>
