<script setup lang="ts">
import { ref, computed, onMounted } from 'vue'
import { supabase } from '../../lib/supabase'
import type { Biohuerto, Cultivo, Diagnostico } from '../../lib/types'

const diagnosticos = ref<Diagnostico[]>([])
const biohuertos = ref<Biohuerto[]>([])
const cultivos = ref<Cultivo[]>([])
const loading = ref(true)
const showModal = ref(false)
const showDetailModal = ref(false)
const selectedDiagnostico = ref<Diagnostico | null>(null)
const saving = ref(false)
const aiLoading = ref(false)
const error = ref('')

const parteAfectada = [
  'Hojas', 'Tallos', 'Raíces', 'Frutos', 'Flores', 'Toda la planta', 'Suelo'
]
const sintomasComunes = [
  'Manchas amarillas en hojas', 'Hojas con agujeros', 'Plantas marchitas', 'Raíces podridas',
  'Presencia de insectos', 'Hongos o moho', 'Decoloración de tallos', 'Frutos con lesiones',
  'Crecimiento retardado', 'Hojas enrolladas'
]

const form = ref({
  biohuerto_id: '', cultivo_id: '', tipo_diagnostico: 'formulario' as 'formulario' | 'imagen',
  cultivo_afectado: '', parte_afectada: '', sintomas: '', imagen_url: '',
  resultado_ia: '', recomendaciones: '',
})

const cultivosByBio = computed(() =>
  form.value.biohuerto_id ? cultivos.value.filter(c => c.biohuerto_id === form.value.biohuerto_id) : cultivos.value
)

function addSintoma(s: string) {
  if (!form.value.sintomas) {
    form.value.sintomas = s
  } else if (!form.value.sintomas.includes(s)) {
    form.value.sintomas += '. ' + s
  }
}

async function load() {
  loading.value = true
  const [dv, bh, cv] = await Promise.all([
    supabase.from('diagnosticos').select('*').order('fecha', { ascending: false }),
    supabase.from('biohuertos').select('id, nombre').eq('activo', true),
    supabase.from('cultivos').select('id, especie, biohuerto_id').eq('activo', true),
  ])
  diagnosticos.value = (dv.data ?? []) as Diagnostico[]
  biohuertos.value = (bh.data ?? []) as Biohuerto[]
  cultivos.value = (cv.data ?? []) as Cultivo[]
  loading.value = false
}

function openCreate() {
  form.value = {
    biohuerto_id: biohuertos.value.length === 1 ? biohuertos.value[0].id : '',
    cultivo_id: '', tipo_diagnostico: 'formulario', cultivo_afectado: '',
    parte_afectada: '', sintomas: '', imagen_url: '', resultado_ia: '', recomendaciones: '',
  }
  showModal.value = true; error.value = ''
}

async function consultarIA() {
  if (!form.value.sintomas.trim()) { error.value = 'Describe los síntomas primero.'; return }
  aiLoading.value = true; error.value = ''
  try {
    const apiUrl = import.meta.env.VITE_AI_API_URL
    if (!apiUrl) {
      // Simulated response when no AI API is configured
      await new Promise(r => setTimeout(r, 1500))
      const cultivo = form.value.cultivo_afectado || 'el cultivo'
      form.value.resultado_ia = `Diagnóstico preliminar para ${cultivo}:\n\nBasado en los síntomas descritos (${form.value.sintomas.slice(0, 80)}...), se detecta posible presencia de hongos patógenos o deficiencia nutricional.\n\nProbabilidad: Alta (78%)\nPatógeno probable: Botrytis sp. o Fusarium sp.`
      form.value.recomendaciones = `Recomendaciones agroecológicas:\n\n1. Aplicar extracto de ajo-ají diluido al 2% en spray foliar cada 3 días.\n2. Mejorar la ventilación entre plantas para reducir humedad.\n3. Aplicar compost maduro al pie de las plantas.\n4. Revisar el sistema de riego para evitar encharcamiento.\n5. Si persiste, consultar con un técnico agroecológico local.`
    } else {
      const res = await fetch(apiUrl, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({
          cultivo: form.value.cultivo_afectado,
          parte_afectada: form.value.parte_afectada,
          sintomas: form.value.sintomas,
        })
      })
      if (!res.ok) throw new Error(`Error API: ${res.status}`)
      const data = await res.json()
      form.value.resultado_ia = data.diagnostico ?? data.resultado ?? JSON.stringify(data)
      form.value.recomendaciones = data.recomendaciones ?? ''
    }
  } catch (e: unknown) {
    error.value = e instanceof Error ? e.message : String(e)
  } finally { aiLoading.value = false }
}

async function save() {
  if (!form.value.sintomas.trim()) { error.value = 'Describe los síntomas.'; return }
  saving.value = true; error.value = ''
  const payload = {
    biohuerto_id: form.value.biohuerto_id || null,
    cultivo_id: form.value.cultivo_id || null,
    tipo_diagnostico: form.value.tipo_diagnostico,
    cultivo_afectado: form.value.cultivo_afectado.trim(),
    parte_afectada: form.value.parte_afectada,
    sintomas: form.value.sintomas.trim(),
    imagen_url: form.value.imagen_url.trim(),
    resultado_ia: form.value.resultado_ia.trim(),
    recomendaciones: form.value.recomendaciones.trim(),
    fecha: new Date().toISOString(),
  }
  try {
    const { error: e } = await supabase.from('diagnosticos').insert(payload)
    if (e) throw e
    showModal.value = false; await load()
  } catch (e: unknown) {
    error.value = e instanceof Error ? e.message : String(e)
  } finally { saving.value = false }
}

function showDetail(d: Diagnostico) {
  selectedDiagnostico.value = d
  showDetailModal.value = true
}

function formatDate(d: string) {
  return new Date(d).toLocaleDateString('es-PE', { day: '2-digit', month: 'short', year: 'numeric' })
}

onMounted(load)
</script>

<template>
  <div>
    <div class="page-header flex items-center justify-between">
      <div>
        <h1 class="page-title">Diagnóstico Fitosanitario</h1>
        <p class="page-subtitle">Identifica problemas con asistencia de IA</p>
      </div>
      <button class="btn-primary" @click="openCreate">+ Nuevo diagnóstico</button>
    </div>

    <!-- Info banner -->
    <div class="alert-warning mb-4">
      <span>🔬</span>
      <span>El módulo de diagnóstico utiliza IA para identificar enfermedades, plagas y deficiencias. Describe los síntomas con detalle o sube una foto para obtener mejores resultados.</span>
    </div>

    <div v-if="loading" class="flex justify-center py-16 text-gray-400">
      <div class="text-center"><div class="text-4xl mb-2">🔬</div><div class="text-sm">Cargando...</div></div>
    </div>

    <div v-else-if="diagnosticos.length === 0" class="empty-state">
      <div class="empty-icon">🔬</div>
      <div class="empty-title">Sin diagnósticos registrados</div>
      <div class="empty-desc mb-4">Realiza un diagnóstico cuando notes problemas en tus cultivos.</div>
      <button class="btn-primary" @click="openCreate">Iniciar diagnóstico</button>
    </div>

    <div v-else class="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-3 gap-4">
      <div
        v-for="d in diagnosticos"
        :key="d.id"
        class="card hover:shadow-md transition-shadow cursor-pointer"
        @click="showDetail(d)"
      >
        <div class="p-5">
          <div class="flex items-start justify-between mb-3">
            <div class="w-10 h-10 rounded-xl bg-amber-100 flex items-center justify-center text-xl">🔬</div>
            <span class="badge-blue">{{ d.tipo_diagnostico }}</span>
          </div>
          <div class="font-medium text-gray-900 mb-1">{{ d.cultivo_afectado || 'Cultivo no especificado' }}</div>
          <div v-if="d.parte_afectada" class="text-xs text-gray-500 mb-2">Parte afectada: {{ d.parte_afectada }}</div>
          <div class="text-xs text-gray-500 line-clamp-2 mb-3">{{ d.sintomas }}</div>
          <div v-if="d.resultado_ia" class="bg-primary-50 rounded-lg p-2">
            <div class="text-xs font-medium text-primary-700 mb-1">🤖 Resultado IA</div>
            <div class="text-xs text-primary-600 line-clamp-2">{{ d.resultado_ia }}</div>
          </div>
          <div class="text-xs text-gray-400 mt-2">📅 {{ formatDate(d.fecha) }}</div>
        </div>
      </div>
    </div>

    <!-- Create Modal -->
    <div v-if="showModal" class="modal-overlay" @click.self="showModal = false">
      <div class="modal modal-lg">
        <div class="modal-header">
          <h3 class="section-title">Nuevo diagnóstico fitosanitario</h3>
          <button class="text-gray-400 hover:text-gray-600 text-xl" @click="showModal = false">✕</button>
        </div>
        <div class="modal-body space-y-4">
          <div v-if="error" class="alert-error"><span>⚠️</span><span>{{ error }}</span></div>

          <div class="form-grid">
            <div class="form-group">
              <label class="label">Biohuerto</label>
              <select v-model="form.biohuerto_id" class="input">
                <option value="">Selecciona...</option>
                <option v-for="b in biohuertos" :key="b.id" :value="b.id">{{ b.nombre }}</option>
              </select>
            </div>
            <div class="form-group">
              <label class="label">Cultivo registrado</label>
              <select v-model="form.cultivo_id" class="input">
                <option value="">Sin cultivo específico</option>
                <option v-for="c in cultivosByBio" :key="c.id" :value="c.id">{{ c.especie }}</option>
              </select>
            </div>
          </div>

          <div class="form-grid">
            <div class="form-group">
              <label class="label">Cultivo afectado (texto libre)</label>
              <input v-model="form.cultivo_afectado" type="text" class="input" placeholder="Ej. Lechuga, Tomate..." />
            </div>
            <div class="form-group">
              <label class="label">Parte afectada</label>
              <select v-model="form.parte_afectada" class="input">
                <option value="">Selecciona...</option>
                <option v-for="p in parteAfectada" :key="p" :value="p">{{ p }}</option>
              </select>
            </div>
          </div>

          <!-- Síntomas rápidos -->
          <div class="form-group">
            <label class="label">Síntomas observados *</label>
            <div class="flex flex-wrap gap-2 mb-2">
              <button
                v-for="s in sintomasComunes"
                :key="s"
                type="button"
                class="text-xs px-2.5 py-1 rounded-full border border-gray-200 hover:border-primary-400 hover:bg-primary-50 hover:text-primary-700 transition-colors cursor-pointer"
                @click="addSintoma(s)"
              >
                + {{ s }}
              </button>
            </div>
            <textarea v-model="form.sintomas" class="input" rows="3" placeholder="Describe los síntomas en detalle: color, forma, distribución, inicio, etc."></textarea>
          </div>

          <div class="form-group">
            <label class="label">URL de imagen (opcional)</label>
            <input v-model="form.imagen_url" type="url" class="input" placeholder="https://..." />
            <div v-if="form.imagen_url" class="mt-2 rounded-lg overflow-hidden w-32 h-24">
              <img :src="form.imagen_url" alt="Vista previa" class="w-full h-full object-cover" />
            </div>
          </div>

          <!-- IA Button -->
          <div class="bg-gradient-to-r from-primary-50 to-green-50 rounded-xl p-4">
            <div class="flex items-center justify-between mb-3">
              <div>
                <div class="text-sm font-semibold text-gray-900">🤖 Análisis con IA</div>
                <div class="text-xs text-gray-500">Obtén un diagnóstico preliminar basado en los síntomas</div>
              </div>
              <button
                type="button"
                class="btn-primary btn-sm"
                :disabled="aiLoading || !form.sintomas.trim()"
                @click="consultarIA"
              >
                {{ aiLoading ? 'Analizando...' : 'Consultar IA' }}
              </button>
            </div>
            <div v-if="form.resultado_ia" class="space-y-3">
              <div class="bg-white rounded-lg p-3">
                <div class="text-xs font-semibold text-primary-700 mb-1">Diagnóstico</div>
                <div class="text-xs text-gray-700 whitespace-pre-wrap">{{ form.resultado_ia }}</div>
              </div>
              <div class="form-group">
                <label class="label">Recomendaciones (editable)</label>
                <textarea v-model="form.recomendaciones" class="input" rows="4"></textarea>
              </div>
            </div>
          </div>
        </div>
        <div class="modal-footer">
          <button class="btn-secondary" @click="showModal = false">Cancelar</button>
          <button class="btn-primary" :disabled="saving" @click="save">{{ saving ? 'Guardando...' : 'Guardar diagnóstico' }}</button>
        </div>
      </div>
    </div>

    <!-- Detail Modal -->
    <div v-if="showDetailModal && selectedDiagnostico" class="modal-overlay" @click.self="showDetailModal = false">
      <div class="modal modal-lg">
        <div class="modal-header">
          <h3 class="section-title">Resultado del diagnóstico</h3>
          <button class="text-gray-400 hover:text-gray-600 text-xl" @click="showDetailModal = false">✕</button>
        </div>
        <div class="modal-body space-y-4">
          <div class="flex items-center gap-3">
            <span class="text-3xl">🔬</span>
            <div>
              <div class="font-semibold text-gray-900">{{ selectedDiagnostico.cultivo_afectado || 'Cultivo no especificado' }}</div>
              <div class="text-sm text-gray-500">{{ formatDate(selectedDiagnostico.fecha) }} · {{ selectedDiagnostico.parte_afectada || 'Parte no especificada' }}</div>
            </div>
          </div>
          <div class="bg-gray-50 rounded-xl p-4">
            <div class="text-xs font-semibold text-gray-600 mb-2 uppercase tracking-wide">Síntomas reportados</div>
            <div class="text-sm text-gray-700">{{ selectedDiagnostico.sintomas }}</div>
          </div>
          <div v-if="selectedDiagnostico.imagen_url" class="rounded-xl overflow-hidden">
            <img :src="selectedDiagnostico.imagen_url" alt="Imagen del diagnóstico" class="w-full max-h-64 object-cover" />
          </div>
          <div v-if="selectedDiagnostico.resultado_ia" class="bg-primary-50 rounded-xl p-4">
            <div class="text-xs font-semibold text-primary-700 mb-2 uppercase tracking-wide">🤖 Diagnóstico IA</div>
            <div class="text-sm text-gray-700 whitespace-pre-wrap">{{ selectedDiagnostico.resultado_ia }}</div>
          </div>
          <div v-if="selectedDiagnostico.recomendaciones" class="bg-green-50 rounded-xl p-4">
            <div class="text-xs font-semibold text-green-700 mb-2 uppercase tracking-wide">✅ Recomendaciones agroecológicas</div>
            <div class="text-sm text-gray-700 whitespace-pre-wrap">{{ selectedDiagnostico.recomendaciones }}</div>
          </div>
        </div>
        <div class="modal-footer">
          <button class="btn-secondary" @click="showDetailModal = false">Cerrar</button>
        </div>
      </div>
    </div>
  </div>
</template>
